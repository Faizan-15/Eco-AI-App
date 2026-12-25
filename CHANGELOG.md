# Changelog

## v2.0.0 — 2026-12-25
### Model & Inference
- Upgraded from the 5-class model to a 6-class **EfficientNetV2B0 FP16 TFLite** model (`11.34 MB`, adding `other`).
- Achieved **89.51%** accuracy and **0.8904** Macro F1 across `4,261` held-out test images (`99.98%` top-1 agreement with FP32).
- Moved EXIF orientation fix, center square crop, and bilinear resize into a Dart `Isolate`.
- Enforced input/output tensor validation while keeping raw `[0, 255]` `float32` RGB inputs.

### UI & UX
- Migrated all imports to `package:material_ui/material_ui.dart` (`No issues found!` on `flutter analyze`).
- Applied a Material 3 theme and shared `WasteInfo` metadata across all 6 categories.
- Redesigned Home, Scanning, Result, History, and About screens with square viewfinder guides, 3-tier confidence bands, 1-tap Glass vs. Plastic check, 6-class probability bars, offline latency tags, category filters, delete confirmations, and detail sheets.

### Quality, CI & Documentation
- Added 4 Flutter unit test suites, GitHub Actions CI workflows for Flutter and Python ML checks, PR/issue templates, `ml/` reproducibility files, and `docs/` technical documentation.
