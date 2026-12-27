# Architecture

EcoSort AI is a Flutter application using **Firebase Authentication** for account access while keeping waste inference and scan history 100% local-first with zero network dependencies during scanning or history management.

## Layers
- **Entry & Theme (`ecosortai/lib/main.dart`)** — Initializes Flutter bindings and Firebase (`firebase_options.dart`), and configures Material 3 theming (including shared `InputDecorationThemeData`, button, card, and snackbar styles) with `package:material_ui/material_ui.dart`.
- **Routing (`ecosortai/lib/app_routes.dart`)** — Centralizes named routes (`/` splash, `/login`, `/signup`, `/home`) via `onGenerateRoute`.
- **Auth Service (`ecosortai/lib/services/auth_service.dart`)** — Wraps `FirebaseAuth` for email/password sign-up, sign-in, password reset, sign-out, display-name helpers, error mapping, and unit-testable form validators.
- **Metadata Utility (`ecosortai/lib/utils/waste_info.dart`)** — Central registry mapping all 6 classes (`plastic`, `paper`, `glass`, `metal`, `organic`, `other`) to display names, bin labels, colors, icons, disposal rules, prep tips, and eco tips.
- **Inference Service (`ecosortai/lib/services/classification_service.dart`)** — Lazily loads and caches the TFLite interpreter, validates tensor shapes (`[1, 224, 224, 3]` in, `[1, 6]` out), and offloads EXIF correction, center square cropping, and bilinear resizing into a Dart `Isolate`.
- **History Service (`ecosortai/lib/services/history_service.dart`)** — Persists scan thumbnails in app documents (`scan_images/`) and metadata in SQLite (`ecosort_history.db`).
- **Presentation (`ecosortai/lib/screens/`)** — `SplashScreen`, `LoginScreen`, `SignupScreen`, `HomeScreen`, `ScanningScreen`, `ResultScreen`, `HistoryScreen`, and `AboutScreen`.

## Navigation & Auth Flow
1. `SplashScreen` (`/`) runs its entrance animation in parallel with checking `AuthService.instance.currentUser` / `authStateChanges`.
2. Active session routes straight to `HomeScreen` (`/home`); otherwise, users land on `LoginScreen` (`/login`) with links to `SignupScreen` (`/signup`) and password reset.
3. Successful sign-in or registration clears the back stack into `HomeScreen`, which exposes a confirmation dialog to sign out back to `LoginScreen`.

## SQLite Schema (`scans`)
| Column | Type | Notes |
|---|---|---|
| `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` | Row identifier |
| `image_path` | `TEXT NOT NULL` | App-private copied JPEG path |
| `category` | `TEXT NOT NULL` | Lowercase class label |
| `confidence` | `REAL NOT NULL` | Probability in `[0.0, 1.0]` |
| `scanned_at` | `TEXT NOT NULL` | ISO-8601 timestamp |

## End-to-End Inference Flow
1. User captures or selects an image via `image_picker`.
2. `Isolate.run` decodes bytes, bakes EXIF orientation, center-crops to a square, and bilinear-resizes to `224×224` raw RGB `[0, 255]`.
3. `tflite_flutter` executes `ecosort_model.tflite` (FP16) and returns 6 softmax probabilities.
4. `ClassificationResult` computes confidence tier, Top-2, and Glass-vs-Plastic guardrail status for `ResultScreen`.
