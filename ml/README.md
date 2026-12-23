# ML Pipeline (`ml/`)

Contains the training, TFLite evaluation, and metadata artifacts behind the shipped `11.34 MB` FP16 model in `ecosortai/assets/models/ecosort_model.tflite`.

## Files
- `train_efficientnetv2b0.py` — Two-stage EfficientNetV2B0 training and TFLite export script.
- `evaluate_tflite.py` — Evaluates `.tflite` binaries on `val`/`test` splits, sweeps confidence thresholds, checks FP32 vs FP16 agreement, and classifies custom phone photos.
- `eval_report_test.json` — Raw evaluation metrics across `4,261` held-out test images.
- `model_metadata.json` — Machine-readable input/output tensor contract and threshold settings.
- `requirements.txt` — Python environment dependencies.

## Usage
```bash
pip install -r ml/requirements.txt
python ml/evaluate_tflite.py
python ml/evaluate_tflite.py --skip-split --photos-dir path/to/real_photos --photo-mode center
```

## Input Contract
Feed raw `[0, 255]` `float32` RGB pixels shaped `[1, 224, 224, 3]` after EXIF correction, center square crop, and bilinear resize. Do not divide by `255.0`.
