# Model Evaluation Summary

## Held-Out Test Split (`4,261` images)

| Variant | Size | Errors | Accuracy | Macro F1 | Weighted F1 | Mean Conf. | Avg CPU Latency (desktop) |
|---|---:|---:|---:|---:|---:|---:|---:|
| FP32 | 22.41 MB | 446 | 89.53% | 0.8907 | 0.8958 | 84.13% | 33.59 ms/img |
| **FP16 (shipped)** | **11.34 MB** | **447** | **89.51%** | **0.8904** | **0.8955** | **84.12%** | **33.98 ms/img** |

- **FP32 vs FP16 agreement:** `99.98%` top-1 agreement (`max_diff = 0.004778`, `mean_diff = 0.000145`).

## Per-Class Metrics (FP16)

| Class | Precision | Recall | F1 | Support |
|---|---:|---:|---:|---:|
| glass | 0.8973 | 0.8896 | 0.8934 | 589 |
| metal | 0.7819 | 0.9256 | 0.8477 | 457 |
| organic | 0.8776 | 0.9136 | 0.8952 | 463 |
| paper | 0.9335 | 0.9243 | 0.9288 | 911 |
| plastic | 0.8876 | 0.8399 | 0.8631 | 818 |
| other | 0.9356 | 0.8944 | 0.9145 | 1,023 |

## Top Confused Pairs (`true -> pred`)
1. `plastic -> metal` (46)
2. `plastic -> glass` (33)
3. `other -> metal` (31)
4. `paper -> other` (30)
5. `glass -> plastic` (30)
6. `other -> plastic` (28)

Raw JSON report: [`ml/eval_report_test.json`](../ml/eval_report_test.json).
