# Confidence Policy & Guardrails

Derived from the FP16 threshold sweep across `4,261` held-out test images:

| Threshold | Coverage | Accepted Accuracy | Rejected | Errors Caught |
|---:|---:|---:|---:|---:|
| 0.40 | 98.15% | 90.53% | 1.85% | 11.41% |
| 0.50 | 93.43% | 92.54% | 6.57% | 33.56% |
| 0.60 | 87.16% | 94.80% | 12.84% | 56.82% |
| 0.65 | 83.69% | 95.65% | 16.31% | 65.32% |
| **0.70** | **79.35%** | **96.60%** | **20.65%** | **74.27%** |
| 0.75 | 75.10% | 97.28% | 24.90% | 80.54% |
| 0.80 | 70.38% | 98.03% | 29.62% | 86.80% |
| 0.85 | 64.21% | 98.83% | 35.79% | 92.84% |
| 0.90 | 55.29% | 99.19% | 44.71% | 95.75% |

## 3-Tier UI Mapping
- **High (`>= 70%`):** Direct bin recommendation (`96.6%` accuracy inside band).
- **Medium (`50% – 69%`):** Displays Top-2 choice chips so users can confirm the better match.
- **Low (`< 50%`):** Displays a retake prompt asking for closer framing, brighter light, and a plain background.

## Glass vs. Plastic Quick Check
Triggered whenever **both `glass` and `plastic` appear in Top-2**, or whenever **Top-1 is `glass` below `92%`**. Users can confirm `Plastic` or `Glass` in one tap before saving to History.
