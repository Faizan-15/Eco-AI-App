# EcoSort AI

An offline Flutter mobile application that classifies household waste into **6 categories** on-device using an **EfficientNetV2B0 FP16 TensorFlow Lite** model and provides practical disposal guidance.

- **Developer:** Muhammad Faizan Ashraf (BSCS-5B, Institute of Space Technology / KICSIT)
- **Repository:** `https://github.com/Faizan-15/Eco-AI-App`

## Key Features
- **100% Offline Inference:** Runs locally via `tflite_flutter` (`11.34 MB` FP16 model) — no internet required.
- **6 Waste Categories:** `glass`, `metal`, `organic`, `paper`, `plastic`, and `other`.
- **Center-Square Viewfinder:** Matches the exact EXIF-corrected center square crop executed in a background Dart `Isolate`.
- **3-Tier Confidence Policy:** `≥ 70%` direct bin result, `50–69%` Top-2 confirmation chips, `< 50%` retake prompt.
- **Glass vs. Plastic Quick Check:** 1-tap confirmation card when both classes appear in Top-2 or `glass` confidence is below `92%`.
- **Full Score Breakdown & History:** 6-class probability bars, inference latency (ms), SQLite history with category filters, detail sheets, and delete confirmations.

## Model Summary (`4,261` Test Images)
| Metric | Value |
|---|---|
| Architecture | EfficientNetV2B0 (FP16 TFLite) |
| Model Size | `11.34 MB` |
| Input Contract | `[1, 224, 224, 3]` `float32` raw RGB `[0, 255]` |
| Test Accuracy | `89.51%` (`447` errors) |
| Macro / Weighted F1 | `0.8904` / `0.8955` |
| FP32 vs. FP16 Match | `99.98%` top-1 agreement |

## Documentation
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — App layers, isolate pipeline, and SQLite schema
- [`docs/MODEL_EVALUATION.md`](docs/MODEL_EVALUATION.md) — FP32/FP16 benchmarks & per-class metrics
- [`docs/CONFIDENCE_POLICY.md`](docs/CONFIDENCE_POLICY.md) — Threshold sweep & guardrail design
- [`docs/DATASET_AND_BIASES.md`](docs/DATASET_AND_BIASES.md) — Real-photo domain shift findings
- [`docs/DEMO_AND_SUBMISSION.md`](docs/DEMO_AND_SUBMISSION.md) — Demo props & viva guide
- [`docs/ROADMAP.md`](docs/ROADMAP.md) — Planned enhancements
- [`ml/README.md`](ml/README.md) — Training & evaluation scripts

## Setup & Build
```bash
cd ecosortai
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --release
```
Prebuilt release APK: `FlutterAPK File/app-release.apk`
