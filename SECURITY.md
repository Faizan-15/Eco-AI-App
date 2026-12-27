# Security & Privacy

## Authentication & On-Device Processing
EcoSort AI uses **Firebase Authentication** (`Email/Password`) for user sign-in, account creation, and password resets, while image preprocessing, TFLite inference, and scan history remain strictly on the user's device:
- Account credentials, display names, and password-reset emails are handled by Firebase Auth (`ecosortai-c76a0`); session persistence is cached locally so signed-in users stay logged in offline.
- No photos, classification predictions, or scan history records are uploaded to Firebase or any external server.
- Saved scans reside locally inside app-private storage (`ecosort_history.db` and `scan_images/`). History is stored per device rather than per user account and remains on the device after signing out.
- `ecosortai/lib/firebase_options.dart` and `ecosortai/android/app/google-services.json` contain standard Firebase client app identifiers rather than server or admin credentials; never commit Firebase service-account keys.

## Data Removal
Users can delete individual records or clear all scan history from the History screen, removing both the SQLite rows and the copied image files.

## Reporting Issues
Please open a GitHub issue in `https://github.com/Faizan-15/Eco-AI-App/issues` for non-sensitive bugs or security concerns.
