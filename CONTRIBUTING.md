# Contributing to EcoSort AI

## Branch & Commit Style
- Branch from `main` using descriptive names (`feat/...`, `fix/...`, `docs/...`, `test/...`).
- Follow Conventional Commits (`feat(ui): ...`, `fix(ml): ...`, `docs(ml): ...`).
- Keep commits atomic—one logical change per commit.

## Local Checks
```bash
cd ecosortai
flutter pub get
flutter analyze
flutter test
```

For `ml/` changes:
```bash
python -m py_compile ml/train_efficientnetv2b0.py ml/evaluate_tflite.py
python -m json.tool ml/model_metadata.json > /dev/null
```

## Model Contract Guardrails
Never alter `assets/models/labels.txt` ordering or add `/255.0` input scaling in Dart unless the exported `.tflite` graph changes accordingly. EfficientNetV2B0 bakes rescaling inside the model graph.
