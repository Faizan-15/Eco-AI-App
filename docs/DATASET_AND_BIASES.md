# Real-Photo Domain Shift & Known Biases

Testing 6 real phone photographs against the shipped FP16 model revealed classic dataset bias beyond the `89.51%` benchmark score:

## Observed Cases
- **Paper register:** Predicted `paper` cleanly (`90.1%` center crop / `84.5%` stretch).
- **Green translucent PET bottle (Mountain Dew):** Predicted `glass` (`75.1%` center / `93.4%` stretch) because public waste datasets skew heavily toward green glass bottles.
- **Clear rigid plastic cup:** Predicted `glass` (`62.8%` center / `46.1%` stretch) due to identical 2D reflections and transparency cues.
- **Two items in one frame (plastic cup + jar):** Confused single-label classification toward `glass`.
- **Small chrome grooming tool (nail cutter):** Predicted `other` in center crop (`63.5%`, `73.8%`), consistent with recycling rules where `metal` mainly represents cans and foil.

## Current Mitigations (Without Cloud Calls)
1. **Center-square viewfinder** matching model preprocessing to avoid aspect distortion.
2. **One-item-at-a-time scan tips** on the capture screen.
3. **1-tap Glass vs. Plastic disambiguation card** on transparent/glossy predictions.
4. **3-tier confidence UI** instead of blindly trusting low-confidence guesses.
