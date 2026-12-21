# Security & Privacy

## Offline-First Design
EcoSort AI executes image preprocessing, TFLite inference, and scan history storage strictly on the user's device:
- No images or predictions are uploaded to external servers.
- No account, API keys, or cloud credentials are required.
- Saved scans reside locally inside app-private storage (`ecosort_history.db` and `scan_images/`).

## Data Removal
Users can delete individual records or clear all scan history from the History screen, removing both the SQLite rows and the copied image files.

## Reporting Issues
Please open a GitHub issue in `https://github.com/Faizan-15/Eco-AI-App/issues` for non-sensitive bugs or security concerns.
