# Roadmap

## Completed (v2.0.0)
- 6-class EfficientNetV2B0 FP16 TFLite upgrade (`11.34 MB`, `89.51%` test accuracy)
- Background Dart isolate preprocessing matching evaluation crop pipeline
- Redesigned Material 3 UI across all 5 screens
- 3-tier confidence bands and Glass vs. Plastic quick check
- Offline SQLite history filtering, detail sheets, and delete confirmations
- Automated CI workflows, engineering docs, and Flutter unit tests

## Planned Next
- Collect balanced local phone photos (green/clear PET bottles vs. real glass on matching backgrounds) for targeted fine-tuning.
- Add an optional live camera viewfinder mode with real-time framing hints.
- Add export/share support for scan history summaries (CSV/JSON).
- Evaluate INT8 post-training quantization once representative calibration photos are ready.
