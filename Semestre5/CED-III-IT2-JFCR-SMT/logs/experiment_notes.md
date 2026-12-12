# Experiment notes

## 2026-11-21 · First run (Dense, RNN, LSTM)
- Setup: 720 train / 80 validation / 200 test; vocabulary from train only (2,168 tokens); sequence length 20;
  embedding 32; dropout 0.3; Adam; early stopping (patience 3, max 30 epochs); seed 42.
- Default configurations: Dense 16 units, RNN 32, LSTM 32; batch size 32.
- Test results: Dense accuracy 0.745 / κ 0.49 · LSTM 0.655 / κ 0.31 · RNN 0.545 / κ 0.09.
- Observations: strong overfitting (Dense 0.99 train vs 0.74 validation); all models biased toward *positive*.

## 2026-11-21 · Hyperparameter search
- Grid: hidden units {16, 32, 64} × batch size {16, 32}; epochs chosen by early stopping.
- Selection by validation accuracy (ties broken by validation loss); full log in `training_logs.txt`.
- Best configurations: Dense 32 units / batch 32 · RNN 16 / batch 16 · LSTM 64 / batch 32.

## 2026-11-21 · Stability across seeds (42, 7, 123)
| Model | Accuracy | F1 | κ |
|---|---|---|---|
| Dense | 0.742 ± 0.014 | 0.758 ± 0.001 | 0.483 ± 0.029 |
| LSTM | 0.725 ± 0.033 | 0.685 ± 0.077 | 0.450 ± 0.066 |
| RNN | 0.597 ± 0.047 | 0.643 ± 0.063 | 0.193 ± 0.095 |

- After tuning, the LSTM is within seed variation of the Dense network; the RNN remains clearly behind.
- Pending: error analysis, Turing Machine discussion.

## 2026-11-21 · DistilBERT (notebook 04, Colab T4 GPU)
- `distilbert-base-uncased`, original text, max length 64, 3 epochs, learning rate 2e-5, batch 16, seed 42.
- Test results: accuracy 0.865 · precision 0.869 · recall 0.86 · F1 0.864 · κ 0.73.
- Best model so far, ≈ 12 points above the Dense network, with balanced precision and recall; only one seed so far.

## 2026-11-26 · DistilBERT: sigmoid output and three seeds
- Change requested in the follow-up session: the output layer goes from 2 units + softmax (categorical
  cross-entropy) to 1 unit + sigmoid (binary cross-entropy, `BCEWithLogitsLoss`), the same as the other networks.
- Both heads are equivalent for two classes (softmax of two scores = sigmoid of their difference); the change is for
  consistency with the binary task and with the other models.
- Retrained with seeds 42, 7 and 123 (same split, same settings: 3 epochs, lr 2e-5, batch 16).
- Test results (Colab T4 GPU), mean ± std over the three seeds: accuracy 0.858 ± 0.016 · precision 0.872 ± 0.005 ·
  recall 0.840 ± 0.044 · F1 0.855 ± 0.021 · κ 0.717 ± 0.032.
- Seed 42: accuracy 0.870 · κ 0.74 (softmax version with the same seed: 0.865 · κ 0.73), so the change of head does
  not change performance, as expected from the equivalence.
- Seed 7 is the weakest run (accuracy 0.840, recall 0.79). DistilBERT stays ≈ 12 points above the Dense network, far
  more than the variation between seeds.

