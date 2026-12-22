import argparse
import json
import os
import shutil
import time
from pathlib import Path

# Must be set before importing TensorFlow
os.environ.setdefault("TF_ENABLE_ONEDNN_OPTS", "1")
os.environ.setdefault("TF_CPP_MIN_LOG_LEVEL", "2")

import numpy as np
import tensorflow as tf
from tensorflow import keras
from tensorflow.keras import layers

# Optimized starting point for i5-6300U (2C / 4T)
tf.config.threading.set_intra_op_parallelism_threads(4)
tf.config.threading.set_inter_op_parallelism_threads(1)

WORK_DIR = Path(r"C:\ModelTraining")
CLEAN_DIR = WORK_DIR / "data" / "clean"
MODELS_DIR = WORK_DIR / "models"
S1_CACHE_DIR = MODELS_DIR / "s1_cache"
EVAL_DIR = WORK_DIR / "eval"

# Explicit class order: keeps indices 0-4 identical to existing labels.txt
CLASSES = ["glass", "metal", "organic", "paper", "plastic", "other"]
NUM_CLASSES = len(CLASSES)
IMG_SIZE = 224
IMG_EXTS = {".jpg", ".jpeg", ".png", ".webp", ".bmp"}
SEED = 42

keras.utils.set_random_seed(SEED)


def free_gb(path: Path) -> float:
    return shutil.disk_usage(path).free / (1024 ** 3)


def load_raw_size() -> int:
    summary_path = EVAL_DIR / "dataset_summary.json"
    if summary_path.exists():
        data = json.loads(summary_path.read_text(encoding="utf-8"))
        return int(data.get("image_size", 256))
    return 256


def list_split(split_name: str):
    split_dir = CLEAN_DIR / split_name
    if not split_dir.exists():
        raise SystemExit(f"Missing split directory: {split_dir}")
    paths, labels = [], []
    for idx, cls in enumerate(CLASSES):
        cls_dir = split_dir / cls
        if not cls_dir.exists():
            raise SystemExit(f"Missing class directory: {cls_dir}")
        files = sorted(
            p for p in cls_dir.iterdir() if p.is_file() and p.suffix.lower() in IMG_EXTS
        )
        paths.extend(str(p) for p in files)
        labels.extend([idx] * len(files))
    return paths, np.array(labels, dtype=np.int32)


def compute_balanced_weights(labels: np.ndarray) -> dict:
    counts = np.bincount(labels, minlength=NUM_CLASSES)
    total = float(len(labels))
    return {
        i: float(total / (NUM_CLASSES * max(int(counts[i]), 1)))
        for i in range(NUM_CLASSES)
    }


def make_decode_fn(raw_size: int, training: bool):
    def _decode(path, label):
        raw = tf.io.read_file(path)
        img = tf.io.decode_jpeg(raw, channels=3)
        img.set_shape([raw_size, raw_size, 3])
        img = tf.cast(img, tf.float32)  # stay in [0.0, 255.0]

        if training:
            if raw_size > IMG_SIZE:
                img = tf.image.random_crop(img, size=[IMG_SIZE, IMG_SIZE, 3])
            else:
                img = tf.image.resize(img, [IMG_SIZE, IMG_SIZE])
            img = tf.image.random_flip_left_right(img)
            # 20% chance of 90/180/270-degree rotation for handheld angles
            do_rot = tf.random.uniform([]) < 0.20
            k = tf.random.uniform([], minval=1, maxval=4, dtype=tf.int32)
            img = tf.cond(do_rot, lambda: tf.image.rot90(img, k=k), lambda: img)
            img = tf.image.random_brightness(img, max_delta=28.0)
            img = tf.image.random_contrast(img, lower=0.82, upper=1.18)
            img = tf.image.random_saturation(img, lower=0.82, upper=1.18)
            img = tf.clip_by_value(img, 0.0, 255.0)
        else:
            img = tf.image.resize_with_crop_or_pad(img, IMG_SIZE, IMG_SIZE)
            if raw_size < IMG_SIZE:
                img = tf.image.resize(img, [IMG_SIZE, IMG_SIZE])
            img.set_shape([IMG_SIZE, IMG_SIZE, 3])

        y_oh = tf.one_hot(label, depth=NUM_CLASSES, dtype=tf.float32)
        return img, y_oh

    return _decode


def build_eval_ds(paths, labels, raw_size: int, batch_size: int):
    ds = tf.data.Dataset.from_tensor_slices((paths, labels))
    ds = ds.map(make_decode_fn(raw_size, training=False), num_parallel_calls=tf.data.AUTOTUNE)
    return ds.batch(batch_size).prefetch(2)


def build_train_ds(paths, labels, sample_weights, raw_size: int, batch_size: int):
    decode = make_decode_fn(raw_size, training=True)

    def _map_weighted(path, label, weight):
        img, y_oh = decode(path, label)
        return img, y_oh, weight

    rng = np.random.default_rng(SEED)
    perm = rng.permutation(len(paths))
    paths_shuf = [paths[i] for i in perm]
    labels_shuf = labels[perm]
    weights_shuf = sample_weights[perm]

    ds = tf.data.Dataset.from_tensor_slices((paths_shuf, labels_shuf, weights_shuf))
    ds = ds.shuffle(buffer_size=len(paths_shuf), seed=SEED, reshuffle_each_iteration=True)
    ds = ds.map(_map_weighted, num_parallel_calls=tf.data.AUTOTUNE)
    return ds.batch(batch_size).prefetch(2)


def make_backbone():
    return keras.applications.EfficientNetV2B0(
        include_top=False,
        weights="imagenet",
        input_shape=(IMG_SIZE, IMG_SIZE, 3),
        pooling="avg",
        include_preprocessing=True,  # expects raw [0, 255] float32 RGB
    )


def extract_features(base_model, paths, labels, raw_size: int, batch_size: int, split_label: str):
    total = len(paths)
    ds = build_eval_ds(paths, labels, raw_size, batch_size)
    feats_list = []
    processed = 0
    t0 = time.perf_counter()
    print(f"Extracting Stage 1 features for {split_label} ({total:,} images)...")
    for step, (x_batch, _) in enumerate(ds, start=1):
        f_batch = base_model(x_batch, training=False).numpy().astype(np.float32)
        feats_list.append(f_batch)
        processed += f_batch.shape[0]
        if step % 32 == 0 or processed == total:
            elapsed = time.perf_counter() - t0
            rate = processed / max(elapsed, 1e-6)
            eta = (total - processed) / max(rate, 1e-6)
            print(
                f"  [{split_label}] {processed:>6,}/{total:,} ({100*processed/total:5.1f}%) | "
                f"{rate:4.1f} img/s | ETA {eta/60:4.1f} min",
                flush=True,
            )
    return np.concatenate(feats_list, axis=0)


def run_stage1(raw_size: int, batch_size: int, s1_epochs: int, rebuild_cache: bool):
    S1_CACHE_DIR.mkdir(parents=True, exist_ok=True)
    train_paths, train_labels = list_split("train")
    val_paths, val_labels = list_split("val")
    weights = compute_balanced_weights(train_labels)
    sample_weights = np.array([weights[int(c)] for c in train_labels], dtype=np.float32)

    print("\n=== STAGE 1: Cached Frozen EfficientNetV2B0 ===")
    print("Balanced class weights:", {CLASSES[k]: round(v, 3) for k, v in weights.items()})

    f_train_p = S1_CACHE_DIR / "train_feats.npy"
    l_train_p = S1_CACHE_DIR / "train_labels.npy"
    f_val_p = S1_CACHE_DIR / "val_feats.npy"
    l_val_p = S1_CACHE_DIR / "val_labels.npy"

    base_model = make_backbone()
    base_model.trainable = False

    if not rebuild_cache and all(p.exists() for p in (f_train_p, l_train_p, f_val_p, l_val_p)):
        print("Reusing cached Stage 1 features from models/s1_cache/...")
        x_train = np.load(f_train_p)
        cached_tl = np.load(l_train_p)
        x_val = np.load(f_val_p)
        cached_vl = np.load(l_val_p)
        if not (np.array_equal(cached_tl, train_labels) and np.array_equal(cached_vl, val_labels)):
            raise SystemExit("Cached labels mismatch current dataset. Re-run with --rebuild-cache.")
    else:
        x_train = extract_features(base_model, train_paths, train_labels, raw_size, batch_size, "train")
        x_val = extract_features(base_model, val_paths, val_labels, raw_size, batch_size, "val")
        np.save(f_train_p, x_train)
        np.save(l_train_p, train_labels)
        np.save(f_val_p, x_val)
        np.save(l_val_p, val_labels)
        print(f"Saved Stage 1 feature cache to {S1_CACHE_DIR}")

    y_train_oh = keras.utils.to_categorical(train_labels, NUM_CLASSES).astype(np.float32)
    y_val_oh = keras.utils.to_categorical(val_labels, NUM_CLASSES).astype(np.float32)

    feat_in = keras.Input(shape=(x_train.shape[1],), name="features")
    x = layers.Dropout(0.3, name="head_dropout")(feat_in)
    head_dense = layers.Dense(
        NUM_CLASSES,
        activation="softmax",
        kernel_regularizer=keras.regularizers.l2(1e-4),
        name="predictions",
    )
    head_model = keras.Model(feat_in, head_dense(x), name="stage1_head")
    head_model.compile(
        optimizer=keras.optimizers.Adam(1e-3),
        loss=keras.losses.CategoricalCrossentropy(label_smoothing=0.05),
        metrics=["accuracy"],
    )

    print(f"\nTraining Stage 1 head for up to {s1_epochs} epochs...")
    hist = head_model.fit(
        x_train,
        y_train_oh,
        sample_weight=sample_weights,
        validation_data=(x_val, y_val_oh),
        epochs=s1_epochs,
        batch_size=64,
        callbacks=[
            keras.callbacks.ReduceLROnPlateau(
                monitor="val_loss", factor=0.5, patience=3, min_lr=1e-5, verbose=1
            ),
            keras.callbacks.EarlyStopping(
                monitor="val_loss", patience=6, restore_best_weights=True, verbose=1
            ),
        ],
        verbose=2,
    )

    val_loss, val_acc = head_model.evaluate(x_val, y_val_oh, batch_size=64, verbose=0)
    print(f"\nStage 1 best -> val_loss: {val_loss:.4f} | val_accuracy: {val_acc*100:.2f}%")

    # Assemble full end-to-end model reusing trained head_dense directly
    img_in = keras.Input(shape=(IMG_SIZE, IMG_SIZE, 3), name="input_image")
    feat = base_model(img_in, training=False)
    drop = layers.Dropout(0.3, name="head_dropout")(feat)
    out = head_dense(drop)
    full_model = keras.Model(img_in, out, name="ecosort_efficientnetv2b0")
    full_model.compile(
        optimizer=keras.optimizers.Adam(1e-5),
        loss=keras.losses.CategoricalCrossentropy(label_smoothing=0.05),
        metrics=["accuracy"],
    )

    # Sanity check: end-to-end model must match cached-feature head on 1 batch
    sample_ds = build_eval_ds(val_paths[:16], val_labels[:16], raw_size, 16)
    for xb, _ in sample_ds.take(1):
        full_pred = full_model(xb, training=False).numpy()
        head_pred = head_model(x_val[:16], training=False).numpy()
        max_diff = float(np.max(np.abs(full_pred - head_pred)))
        print(f"Stage 1 assembly parity check (max abs diff): {max_diff:.6f}")
        if max_diff > 1e-3:
            raise SystemExit("ERROR: Stage 1 full model does not match cached head!")

    s1_path = MODELS_DIR / "stage1_best.keras"
    full_model.save(s1_path)
    meta = {
        "stage": "stage1",
        "val_loss": float(val_loss),
        "val_accuracy": float(val_acc),
        "epochs_run": len(hist.history["loss"]),
        "classes": CLASSES,
    }
    (EVAL_DIR / "stage1_metrics.json").write_text(json.dumps(meta, indent=2), encoding="utf-8")
    print(f"Saved {s1_path}")


class EpochStateCallback(keras.callbacks.Callback):
    """Persist epoch progress and wall-clock ETA after checkpoint callbacks save."""

    def __init__(self, state_path: Path, total_epochs: int):
        super().__init__()
        self.state_path = state_path
        self.total_epochs = total_epochs
        self.best_val_loss = float("inf")
        self.epoch_start = None
        if state_path.exists():
            data = json.loads(state_path.read_text(encoding="utf-8"))
            self.best_val_loss = float(data.get("best_val_loss", float("inf")))

    def on_epoch_begin(self, epoch, logs=None):
        self.epoch_start = time.perf_counter()
        print(f"\n--- Stage 2 Epoch {epoch + 1}/{self.total_epochs} started ---", flush=True)

    def on_epoch_end(self, epoch, logs=None):
        logs = logs or {}
        val_loss = float(logs.get("val_loss", float("inf")))
        val_acc = float(logs.get("val_accuracy", 0.0))
        if val_loss < self.best_val_loss:
            self.best_val_loss = val_loss
        dur = time.perf_counter() - self.epoch_start if self.epoch_start else 0.0
        remaining = max(0, self.total_epochs - (epoch + 1))
        state = {
            "last_completed_epoch": epoch + 1,
            "best_val_loss": self.best_val_loss,
            "last_val_loss": val_loss,
            "last_val_accuracy": val_acc,
            "last_epoch_minutes": round(dur / 60.0, 2),
        }
        self.state_path.write_text(json.dumps(state, indent=2), encoding="utf-8")
        print(
            f"Epoch {epoch + 1} done in {dur/60:.1f} min | val_loss: {val_loss:.4f} "
            f"| val_acc: {val_acc*100:.2f}% | est remaining: {(remaining*dur)/60:.1f} min",
            flush=True,
        )


def unfreeze_top_layers(full_model: keras.Model, unfreeze_n: int):
    base_model = None
    for layer in full_model.layers:
        if isinstance(layer, keras.Model) and "efficientnetv2" in layer.name.lower():
            base_model = layer
            break
    if base_model is None:
        raise SystemExit("Could not locate EfficientNetV2B0 backbone inside stage1_best.keras.")

    base_model.trainable = True
    for layer in base_model.layers[:-unfreeze_n]:
        layer.trainable = False
    for layer in base_model.layers:
        if isinstance(layer, layers.BatchNormalization):
            layer.trainable = False

    n_trainable_base = sum(1 for l in base_model.layers if l.trainable)
    print(f"Unfroze {n_trainable_base} non-BatchNorm layers out of last {unfreeze_n} backbone layers.")


def run_stage2(raw_size: int, batch_size: int, s2_epochs: int, unfreeze_n: int, resume: bool):
    s1_path = MODELS_DIR / "stage1_best.keras"
    s2_latest = MODELS_DIR / "stage2_latest.keras"
    s2_best = MODELS_DIR / "stage2_best.keras"
    state_path = MODELS_DIR / "stage2_state.json"
    csv_log = EVAL_DIR / "stage2_history.csv"

    print("\n=== STAGE 2: Resumable Partial Fine-Tuning ===")
    if resume and s2_latest.exists() and state_path.exists():
        state = json.loads(state_path.read_text(encoding="utf-8"))
        start_epoch = int(state.get("last_completed_epoch", 0))
        if start_epoch >= s2_epochs:
            print(f"Already completed {start_epoch}/{s2_epochs} epochs. Skipping to export.")
            return
        print(f"Resuming from {s2_latest} at epoch {start_epoch + 1}/{s2_epochs}...")
        full_model = keras.models.load_model(s2_latest)
        # Re-state trainable counts (optimizer state stays preserved)
        print(f"Loaded model trainable tensors: {len(full_model.trainable_weights)}")
    else:
        if not s1_path.exists():
            raise SystemExit(f"Missing {s1_path}. Run with --stage s1 or --stage all first.")
        if state_path.exists():
            state_path.unlink()
        start_epoch = 0
        print(f"Starting fresh Stage 2 from {s1_path}...")
        full_model = keras.models.load_model(s1_path)
        unfreeze_top_layers(full_model, unfreeze_n)
        full_model.compile(
            optimizer=keras.optimizers.Adam(1e-5),
            loss=keras.losses.CategoricalCrossentropy(label_smoothing=0.05),
            metrics=["accuracy"],
        )
        print(f"Compiled Stage 2 trainable tensors: {len(full_model.trainable_weights)}")

    train_paths, train_labels = list_split("train")
    val_paths, val_labels = list_split("val")
    weights = compute_balanced_weights(train_labels)
    sample_weights = np.array([weights[int(c)] for c in train_labels], dtype=np.float32)

    train_ds = build_train_ds(train_paths, train_labels, sample_weights, raw_size, batch_size)
    val_ds = build_eval_ds(val_paths, val_labels, raw_size, batch_size)

    # Callback order matters: checkpoints + CSV flush BEFORE state file updates
    callbacks = [
        keras.callbacks.ModelCheckpoint(
            str(s2_best), monitor="val_loss", save_best_only=True, verbose=1
        ),
        keras.callbacks.ModelCheckpoint(
            str(s2_latest), monitor="val_loss", save_best_only=False, verbose=0
        ),
        keras.callbacks.ReduceLROnPlateau(
            monitor="val_loss", factor=0.5, patience=1, min_lr=1e-6, verbose=1
        ),
        keras.callbacks.CSVLogger(str(csv_log), append=(resume and start_epoch > 0)),
        EpochStateCallback(state_path, total_epochs=s2_epochs),
        keras.callbacks.EarlyStopping(monitor="val_loss", patience=2, verbose=1),
    ]

    full_model.fit(
        train_ds,
        validation_data=val_ds,
        initial_epoch=start_epoch,
        epochs=s2_epochs,
        callbacks=callbacks,
        verbose=1,
    )


def pick_best_checkpoint():
    s1_path = MODELS_DIR / "stage1_best.keras"
    s2_best = MODELS_DIR / "stage2_best.keras"
    s1_meta = EVAL_DIR / "stage1_metrics.json"
    s2_state = MODELS_DIR / "stage2_state.json"

    s1_loss = float("inf")
    if s1_meta.exists():
        s1_loss = float(json.loads(s1_meta.read_text(encoding="utf-8")).get("val_loss", float("inf")))

    s2_loss = float("inf")
    if s2_state.exists():
        s2_loss = float(json.loads(s2_state.read_text(encoding="utf-8")).get("best_val_loss", float("inf")))

    if s2_best.exists() and s2_loss <= s1_loss:
        print(f"\nSelected Stage 2 best checkpoint ({s2_best.name}, val_loss={s2_loss:.4f} vs S1 {s1_loss:.4f})")
        return s2_best
    if s1_path.exists():
        print(f"\nSelected Stage 1 best checkpoint ({s1_path.name}, val_loss={s1_loss:.4f})")
        return s1_path
    raise SystemExit("No saved .keras checkpoint found to export.")


def verify_tflite(
    blob: bytes,
    label: str,
    keras_out: np.ndarray,
    sample_img: np.ndarray,
    tol: float,
    min_mb: float,
):
    size_mb = len(blob) / (1024 ** 2)
    interpreter = tf.lite.Interpreter(model_content=blob)
    try:
        interpreter.allocate_tensors()
        in_det = interpreter.get_input_details()[0]
        out_det = interpreter.get_output_details()[0]

        if list(in_det["shape"]) != [1, IMG_SIZE, IMG_SIZE, 3] or in_det["dtype"] != np.float32:
            raise RuntimeError(f"{label}: unexpected input {in_det['shape']} {in_det['dtype']}")
        if list(out_det["shape"]) != [1, NUM_CLASSES] or out_det["dtype"] != np.float32:
            raise RuntimeError(f"{label}: unexpected output {out_det['shape']} {out_det['dtype']}")

        interpreter.set_tensor(in_det["index"], sample_img)
        interpreter.invoke()
        tflite_out = interpreter.get_tensor(out_det["index"]).copy()
    finally:
        del interpreter

    if not np.isfinite(tflite_out).all():
        raise RuntimeError(f"{label}: non-finite output detected: {tflite_out}")

    prob_sum = float(np.sum(tflite_out))
    diff = float(np.max(np.abs(tflite_out - keras_out)))
    if size_mb < min_mb:
        raise RuntimeError(f"{label}: suspiciously small file ({size_mb:.2f} MB < {min_mb:.2f} MB)")
    if abs(prob_sum - 1.0) > 1e-2:
        raise RuntimeError(f"{label}: probabilities do not sum to 1 (sum={prob_sum:.5f})")
    if diff > tol:
        raise RuntimeError(f"{label}: max_diff {diff:.6f} exceeds tolerance {tol}")

    top_idx = int(np.argmax(tflite_out[0]))
    print(
        f"  [PASS] {label}: {size_mb:.2f} MB | in={in_det['shape'].tolist()} float32 "
        f"| out={out_det['shape'].tolist()} float32 | sum={prob_sum:.5f} | max_diff={diff:.6f} "
        f"| top={CLASSES[top_idx]} ({tflite_out[0][top_idx]*100:.2f}%)"
    )
    

def export_models(raw_size: int):
    print("\n=== EXPORT: TensorFlow Lite (float32 + float16) + labels.txt ===")
    ckpt = pick_best_checkpoint()
    model = keras.models.load_model(ckpt, compile=False)

    # Write exact labels.txt
    labels_path = MODELS_DIR / "labels.txt"
    labels_path.write_text("\n".join(CLASSES) + "\n", encoding="utf-8")
    print(f"Saved {labels_path}")

    # Static batch=1 wrapper for clean Method A conversion
    s_in = keras.Input(batch_shape=(1, IMG_SIZE, IMG_SIZE, 3), dtype=tf.float32, name="input_image")
    static_model = keras.Model(s_in, model(s_in, training=False), name="ecosort_static")

    # 1 real validation image for export verification
    val_paths, val_labels = list_split("val")
    sample_ds = build_eval_ds(val_paths[:1], val_labels[:1], raw_size, 1)
    sample_img = next(iter(sample_ds))[0].numpy()
    keras_out = static_model(sample_img, training=False).numpy()

    # 1. Float32 TFLite (~22.4 MB)
    fp32_path = MODELS_DIR / "ecosort_efficientnetv2b0_fp32.tflite"
    conv_fp32 = tf.lite.TFLiteConverter.from_keras_model(static_model)
    conv_fp32.target_spec.supported_ops = [tf.lite.OpsSet.TFLITE_BUILTINS]
    blob_fp32 = conv_fp32.convert()
    verify_tflite(blob_fp32, fp32_path.name, keras_out, sample_img, tol=1e-3, min_mb=15.0)
    fp32_path.write_bytes(blob_fp32)

    # 2. Float16 quantized TFLite (~11.2 MB, I/O stays float32)
    fp16_path = MODELS_DIR / "ecosort_efficientnetv2b0_fp16.tflite"
    conv_fp16 = tf.lite.TFLiteConverter.from_keras_model(static_model)
    conv_fp16.optimizations = [tf.lite.Optimize.DEFAULT]
    conv_fp16.target_spec.supported_types = [tf.float16]
    conv_fp16.target_spec.supported_ops = [tf.lite.OpsSet.TFLITE_BUILTINS]
    blob_fp16 = conv_fp16.convert()
    verify_tflite(blob_fp16, fp16_path.name, keras_out, sample_img, tol=2e-2, min_mb=8.0)
    fp16_path.write_bytes(blob_fp16)

    print(f"\nExport complete! Free space on C: {free_gb(WORK_DIR):.2f} GB")


def main():
    parser = argparse.ArgumentParser(description="Train EfficientNetV2B0 for EcoSort AI on CPU.")
    parser.add_argument("--stage", choices=["all", "s1", "s2", "export"], default="all")
    parser.add_argument("--batch-size", type=int, default=32)
    parser.add_argument("--s1-epochs", type=int, default=30)
    parser.add_argument("--s2-epochs", type=int, default=4)
    parser.add_argument("--unfreeze-layers", type=int, default=30)
    parser.add_argument("--resume", action="store_true", help="Resume Stage 2 from stage2_latest.keras")
    parser.add_argument("--rebuild-cache", action="store_true", help="Force recompute Stage 1 cache")
    args = parser.parse_args()

    MODELS_DIR.mkdir(parents=True, exist_ok=True)
    EVAL_DIR.mkdir(parents=True, exist_ok=True)
    raw_size = load_raw_size()
    print(f"TensorFlow: {tf.__version__} | Raw clean size: {raw_size}x{raw_size} | Free C: {free_gb(WORK_DIR):.2f} GB")

    if args.stage in ("all", "s1"):
        run_stage1(raw_size, args.batch_size, args.s1_epochs, args.rebuild_cache)
    if args.stage in ("all", "s2"):
        run_stage2(raw_size, args.batch_size, args.s2_epochs, args.unfreeze_layers, args.resume)
    if args.stage in ("all", "export"):
        export_models(raw_size)


if __name__ == "__main__":
    main()