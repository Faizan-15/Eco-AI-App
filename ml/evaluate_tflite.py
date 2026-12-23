import argparse
import json
import time
from pathlib import Path

import numpy as np
import tensorflow as tf

from train_efficientnetv2b0 import (
    CLASSES,
    IMG_SIZE,
    MODELS_DIR,
    WORK_DIR,
    build_eval_ds,
    list_split,
)

FP32_NAME = "ecosort_efficientnetv2b0_fp32.tflite"
FP16_NAME = "ecosort_efficientnetv2b0_fp16.tflite"
THRESHOLDS = [0.40, 0.50, 0.60, 0.65, 0.70, 0.75, 0.80, 0.85, 0.90]


def load_and_verify_labels() -> list[str]:
    labels_path = MODELS_DIR / "labels.txt"
    if not labels_path.exists():
        raise FileNotFoundError(f"Missing {labels_path}")
    classes = [
        line.strip()
        for line in labels_path.read_text(encoding="utf-8").splitlines()
        if line.strip()
    ]
    if classes != list(CLASSES):
        raise RuntimeError(
            f"labels.txt mismatch!\n  labels.txt: {classes}\n  CLASSES:    {list(CLASSES)}"
        )
    return classes


def resolve_split(requested: str | None) -> tuple[str, list[str], list[int]]:
    if requested:
        paths, labels = list_split(requested)
        if not paths:
            raise RuntimeError(f"Split '{requested}' returned 0 images.")
        return requested, paths, labels

    for candidate in ("test", "val"):
        try:
            paths, labels = list_split(candidate)
            if paths:
                return candidate, paths, labels
        except Exception:
            continue
    raise RuntimeError("Could not load 'test' or 'val' split from train_efficientnetv2b0.list_split().")


def load_split_images(
    paths: list[str],
    labels: list[int],
    raw_size: int,
    num_classes: int,
) -> tuple[np.ndarray, np.ndarray]:
    ds = build_eval_ds(paths, labels, raw_size, 1)
    images = []
    y_true = []
    for x, y in ds:
        images.append(np.ascontiguousarray(x.numpy()[0], dtype=np.float32))
        lbl = y.numpy()
        if lbl.ndim >= 2 and lbl.shape[-1] == num_classes:
            y_true.append(int(np.argmax(lbl[0])))
        else:
            y_true.append(int(lbl.reshape(-1)[0]))
    return np.stack(images, axis=0), np.array(y_true, dtype=np.int64)


def run_tflite(model_path: Path, images: np.ndarray, num_classes: int) -> tuple[np.ndarray, float, float]:
    blob = model_path.read_bytes()
    size_mb = len(blob) / (1024 ** 2)
    interpreter = tf.lite.Interpreter(model_content=blob)
    try:
        interpreter.allocate_tensors()
        in_det = interpreter.get_input_details()[0]
        out_det = interpreter.get_output_details()[0]
        in_idx = in_det["index"]
        out_idx = out_det["index"]

        expected_in = [1, IMG_SIZE, IMG_SIZE, 3]
        expected_out = [1, num_classes]
        if list(in_det["shape"]) != expected_in or in_det["dtype"] != np.float32:
            raise RuntimeError(f"{model_path.name}: unexpected input {in_det['shape']} {in_det['dtype']}")
        if list(out_det["shape"]) != expected_out or out_det["dtype"] != np.float32:
            raise RuntimeError(f"{model_path.name}: unexpected output {out_det['shape']} {out_det['dtype']}")

        # Warmup so XNNPACK delegate init does not skew latency
        interpreter.set_tensor(in_idx, images[0:1])
        interpreter.invoke()

        n = len(images)
        probs = np.empty((n, num_classes), dtype=np.float32)
        t0 = time.perf_counter()
        for i in range(n):
            interpreter.set_tensor(in_idx, images[i : i + 1])
            interpreter.invoke()
            out = interpreter.get_tensor(out_idx)[0]
            if not np.isfinite(out).all():
                raise RuntimeError(f"{model_path.name}: non-finite output at index {i}: {out}")
            probs[i] = out
            if (i + 1) % 250 == 0 or (i + 1) == n:
                elapsed = time.perf_counter() - t0
                rate = (i + 1) / max(elapsed, 1e-6)
                eta = (n - (i + 1)) / max(rate, 1e-6)
                print(f"    {i + 1}/{n} ({elapsed:.1f}s elapsed, ~{eta:.1f}s left)", flush=True)
        total_s = time.perf_counter() - t0
    finally:
        del interpreter

    avg_ms = (total_s * 1000.0) / max(len(images), 1)
    return probs, size_mb, avg_ms


def compute_metrics(
    probs: np.ndarray,
    y_true: np.ndarray,
    paths: list[str],
    classes: list[str],
    size_mb: float,
    avg_ms: float,
) -> dict:
    num_classes = len(classes)
    total = len(y_true)
    y_pred = np.argmax(probs, axis=1)
    max_conf = np.max(probs, axis=1)
    correct = y_pred == y_true

    cm = np.zeros((num_classes, num_classes), dtype=np.int64)
    for t, p in zip(y_true, y_pred):
        cm[t, p] += 1

    per_class = []
    for i, name in enumerate(classes):
        tp = int(cm[i, i])
        support = int(cm[i, :].sum())
        pred_cnt = int(cm[:, i].sum())
        prec = tp / pred_cnt if pred_cnt else 0.0
        rec = tp / support if support else 0.0
        f1 = (2.0 * prec * rec / (prec + rec)) if (prec + rec) else 0.0
        per_class.append(
            {
                "class": name,
                "precision": round(prec, 4),
                "recall": round(rec, 4),
                "f1": round(f1, 4),
                "support": support,
            }
        )

    macro_f1 = float(np.mean([r["f1"] for r in per_class]))
    weighted_f1 = float(sum(r["f1"] * r["support"] for r in per_class) / max(total, 1))
    accuracy_pct = float(np.mean(correct) * 100.0)
    mean_conf_pct = float(np.mean(max_conf) * 100.0)

    total_errors = int((~correct).sum())
    sweep = []
    for thr in THRESHOLDS:
        mask = max_conf >= thr
        accepted = int(mask.sum())
        cov_pct = (accepted / max(total, 1)) * 100.0
        acc_on_acc = float(correct[mask].mean() * 100.0) if accepted else 0.0
        rej_errors = int((~correct & ~mask).sum())
        err_caught_pct = (rej_errors / total_errors * 100.0) if total_errors else 100.0
        sweep.append(
            {
                "threshold": thr,
                "coverage_pct": round(cov_pct, 2),
                "accepted_acc_pct": round(acc_on_acc, 2),
                "rejected_pct": round(100.0 - cov_pct, 2),
                "errors_caught_pct": round(err_caught_pct, 2),
                "accepted_count": accepted,
            }
        )

    confused = []
    for i in range(num_classes):
        for j in range(num_classes):
            if i != j and cm[i, j] > 0:
                confused.append((int(cm[i, j]), classes[i], classes[j]))
    confused.sort(reverse=True)
    top_confused = [
        {"count": c, "true": t, "pred": p} for c, t, p in confused[:10]
    ]

    wrong_idx = np.where(~correct)[0]
    wrong_sorted = wrong_idx[np.argsort(-max_conf[wrong_idx])]
    high_conf_errors = []
    for idx in wrong_sorted[:10]:
        raw_p = Path(paths[int(idx)])
        short_p = f"{raw_p.parent.name}/{raw_p.name}"
        high_conf_errors.append(
            {
                "path": short_p,
                "true": classes[int(y_true[idx])],
                "pred": classes[int(y_pred[idx])],
                "conf": round(float(max_conf[idx]), 4),
            }
        )

    return {
        "size_mb": round(size_mb, 2),
        "samples": total,
        "errors": total_errors,
        "accuracy_pct": round(accuracy_pct, 2),
        "macro_f1": round(macro_f1, 4),
        "weighted_f1": round(weighted_f1, 4),
        "mean_confidence_pct": round(mean_conf_pct, 2),
        "avg_ms_per_image": round(avg_ms, 2),
        "confusion_matrix": cm.tolist(),
        "per_class": per_class,
        "threshold_sweep": sweep,
        "top_confused_pairs": top_confused,
        "high_conf_errors": high_conf_errors,
    }


def print_report(model_name: str, m: dict, classes: list[str]):
    print(f"\n=== {model_name} ({m['size_mb']:.2f} MB) ===")
    print(
        f"Samples: {m['samples']} | Errors: {m['errors']} | Accuracy: {m['accuracy_pct']:.2f}% "
        f"| Macro F1: {m['macro_f1']:.4f} | Weighted F1: {m['weighted_f1']:.4f}"
    )
    print(f"Mean top-1 confidence: {m['mean_confidence_pct']:.2f}% | Avg CPU latency: {m['avg_ms_per_image']:.2f} ms/img")

    print("\nPer-class metrics:")
    print(f"  {'Class':<12} {'Prec':>7} {'Recall':>7} {'F1':>7} {'Support':>8}")
    for row in m["per_class"]:
        print(
            f"  {row['class']:<12} {row['precision']:>7.4f} {row['recall']:>7.4f} "
            f"{row['f1']:>7.4f} {row['support']:>8d}"
        )

    print("\nConfusion matrix (rows = TRUE, cols = PRED):")
    hdr = " " * 12 + "".join(f"{c[:7]:>8}" for c in classes)
    print(hdr)
    for cname, row in zip(classes, m["confusion_matrix"]):
        print(f"  {cname[:10]:<10}" + "".join(f"{v:>8d}" for v in row))

    print("\nConfidence threshold sweep ('uncertain / retake' tuning):")
    print(f"  {'Thr':>5} {'Coverage':>9} {'Acc(acc)':>9} {'Rejected':>9} {'ErrCaught':>10}")
    for s in m["threshold_sweep"]:
        print(
            f"  {s['threshold']:>5.2f} {s['coverage_pct']:>8.2f}% {s['accepted_acc_pct']:>8.2f}% "
            f"{s['rejected_pct']:>8.2f}% {s['errors_caught_pct']:>9.2f}%"
        )

    if m["top_confused_pairs"]:
        print("\nTop confused pairs (true -> pred):")
        for item in m["top_confused_pairs"]:
            print(f"  {item['count']:>4d}x  {item['true']} -> {item['pred']}")

    if m["high_conf_errors"]:
        print("\nHighest-confidence mistakes (check for mislabels / lookalikes):")
        for err in m["high_conf_errors"]:
            print(f"  {err['conf']*100:>5.1f}%  {err['path']:<36} true={err['true']} | pred={err['pred']}")


def eval_custom_photos(photos_dir: Path, model_path: Path, classes: list[str], photo_mode: str):
    from PIL import Image, ImageOps

    exts = {".jpg", ".jpeg", ".png", ".webp"}
    photo_files = sorted(
        [p for p in photos_dir.iterdir() if p.is_file() and p.suffix.lower() in exts],
        key=lambda p: p.name.lower(),
    )
    if not photo_files:
        print(f"\nNo supported images ({', '.join(sorted(exts))}) found in {photos_dir}")
        return

    resample = getattr(Image, "Resampling", Image).BILINEAR
    batch = []
    for p in photo_files:
        with Image.open(p) as im:
            im = ImageOps.exif_transpose(im).convert("RGB")
            if photo_mode == "center":
                w, h = im.size
                side = min(w, h)
                left = (w - side) // 2
                top = (h - side) // 2
                im = im.crop((left, top, left + side, top + side))
            im = im.resize((IMG_SIZE, IMG_SIZE), resample)
            arr = np.asarray(im, dtype=np.float32)  # [0, 255] raw RGB
            batch.append(np.ascontiguousarray(arr))
    images = np.stack(batch, axis=0)

    print(f"\n=== CUSTOM PHOTOS: {photos_dir} ({len(photo_files)} files, mode={photo_mode}) using {model_path.name} ===")
    probs, _, avg_ms = run_tflite(model_path, images, len(classes))
    print(f"Avg CPU latency: {avg_ms:.2f} ms/img\n")
    print(f"  {'File':<32} {'Top-1':<18} {'Top-2':<18}")
    for p, prob in zip(photo_files, probs):
        top2 = np.argsort(-prob)[:2]
        t1 = f"{classes[top2[0]]} ({prob[top2[0]]*100:.1f}%)"
        t2 = f"{classes[top2[1]]} ({prob[top2[1]]*100:.1f}%)"
        print(f"  {p.name[:31]:<32} {t1:<18} {t2:<18}")


def main():
    parser = argparse.ArgumentParser(description="Evaluate EcoSort TFLite models.")
    parser.add_argument("--split", choices=["val", "test"], default=None, help="Defaults to 'test' if available, else 'val'.")
    parser.add_argument("--raw-size", type=int, default=256, help="Raw dataset image size (matches training).")
    parser.add_argument("--limit", type=int, default=0, help="Optional cap on images for a quick smoke check.")
    parser.add_argument("--only", choices=["both", "fp32", "fp16"], default="both")
    parser.add_argument("--photos-dir", type=str, default=None, help="Optional folder of real phone photos to classify.")
    parser.add_argument("--photo-mode", choices=["stretch", "center"], default="stretch")
    parser.add_argument("--skip-split", action="store_true", help="Only run --photos-dir without dataset evaluation.")
    args = parser.parse_args()

    classes = load_and_verify_labels()
    print(f"TF: {tf.__version__} | Classes ({len(classes)}): {classes}")

    if not args.skip_split:
        split_name, paths, labels = resolve_split(args.split)
        if args.limit > 0:
            paths = paths[: args.limit]
            labels = labels[: args.limit]
        print(f"Loading '{split_name}' split ({len(paths)} images, raw_size={args.raw_size})...")
        images, y_true = load_split_images(paths, labels, args.raw_size, len(classes))

        targets = []
        if args.only in ("both", "fp32"):
            targets.append(("fp32", MODELS_DIR / FP32_NAME))
        if args.only in ("both", "fp16"):
            targets.append(("fp16", MODELS_DIR / FP16_NAME))

        raw_probs = {}
        report = {"split": split_name, "classes": classes, "models": {}}

        for tag, path in targets:
            if not path.exists():
                raise FileNotFoundError(f"Missing model file: {path}")
            print(f"\nRunning {path.name} on {len(images)} images...")
            probs, size_mb, avg_ms = run_tflite(path, images, len(classes))
            raw_probs[tag] = probs
            metrics = compute_metrics(probs, y_true, paths, classes, size_mb, avg_ms)
            report["models"][tag] = metrics
            print_report(path.name, metrics, classes)

        if "fp32" in raw_probs and "fp16" in raw_probs:
            p32, p16 = raw_probs["fp32"], raw_probs["fp16"]
            diff = np.abs(p32 - p16)
            agree = float(np.mean(np.argmax(p32, axis=1) == np.argmax(p16, axis=1)) * 100.0)
            cmp = {
                "top1_agreement_pct": round(agree, 4),
                "max_abs_prob_diff": round(float(np.max(diff)), 6),
                "mean_abs_prob_diff": round(float(np.mean(diff)), 6),
            }
            report["fp32_vs_fp16"] = cmp
            print("\n=== fp32 vs fp16 consistency ===")
            print(
                f"Top-1 agreement: {cmp['top1_agreement_pct']:.2f}% | "
                f"max_diff: {cmp['max_abs_prob_diff']:.6f} | "
                f"mean_diff: {cmp['mean_abs_prob_diff']:.6f}"
            )

        out_dir = WORK_DIR / "reports"
        out_dir.mkdir(parents=True, exist_ok=True)
        out_file = out_dir / f"eval_report_{split_name}.json"
        out_file.write_text(json.dumps(report, indent=2), encoding="utf-8")
        print(f"\nSaved full JSON report to {out_file}")

    if args.photos_dir:
        photo_model = MODELS_DIR / (FP32_NAME if args.only == "fp32" else FP16_NAME)
        eval_custom_photos(Path(args.photos_dir), photo_model, classes, args.photo_mode)


if __name__ == "__main__":
    main()