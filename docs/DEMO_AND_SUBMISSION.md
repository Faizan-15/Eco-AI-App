# Demo & Viva Notes

## Reliable Live Demo Props
Bring 5 distinct single items with plain backgrounds:
1. Paper notebook or register (`paper`)
2. Aluminum beverage can (`metal`)
3. Opaque plastic bottle or container (`plastic`)
4. Glass jar or bottle (`glass`)
5. Fruit peel or green leaf (`organic`)

*(Keep a clear plastic bottle handy only if demonstrating the built-in Glass vs. Plastic quick check.)*

## Key Talking Points
- **Why FP16 over FP32?** Cuts model size in half (`22.41 MB` → `11.34 MB`) with `99.98%` top-1 agreement (`89.51%` vs `89.53%`).
- **Why run preprocessing in a Dart `Isolate`?** Prevents UI frame drops during JPEG decoding, EXIF rotation, cropping, and resizing.
- **Why no `/255.0` division in Dart?** EfficientNetV2B0 bakes rescaling layers directly into the TFLite graph.
- **How are clear plastic vs. glass edge cases handled?** Transparent items look nearly identical in 2D RGB, so the app triggers a 1-tap physical confirmation card whenever both classes appear in Top-2 or `glass` is below `92%`.

## Pre-Submission Check
- Verify offline mode (airplane mode) classifies a photo and saves to SQLite History.
- Confirm release APK resides at `FlutterAPK File/app-release.apk`.
