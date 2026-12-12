# CED-III-IT2-JFCR-SMT
Sentiment analysis (positive vs. negative) on Reddit comments from the GoEmotions dataset,
comparing a Dense Neural Network, a vanilla RNN, an LSTM, and a Transformer (DistilBERT).

Integrative Task 2 – Computación y Estructuras Discretas III, Universidad Icesi (2026-2).

## Team
- Juan Felipe Castro Reyes
- Sebastián Mejía Trujillo

## Dataset
GoEmotions comments mapped to binary sentiment: a comment is kept only if all its emotions agree
(neutral, ambiguous and mixed comments are dropped). After removing duplicates and contradictory
texts, 500 comments per class are sampled (`random_state=42`) and split 80/20, stratified
(800 train / 200 test); validation is 10 % of train. Details in [`data/README.md`](data/README.md).

## Models
| Model | Input | Parameters | Notebook |
|---|---|---|---|
| DummyClassifier (baseline) | – | – | `02_baseline_model.ipynb` |
| Dense (embedding + average pooling) | cleaned text, 20 tokens | 96.5 k | `03_dense_rnn_lstm.ipynb` |
| Vanilla RNN | cleaned text, 20 tokens | 98.1 k | `03_dense_rnn_lstm.ipynb` |
| LSTM | cleaned text, 20 tokens | 104.4 k | `03_dense_rnn_lstm.ipynb` |
| DistilBERT (fine-tuned, 1 sigmoid output) | raw text, 64 tokens | 67 M | `04_transformer_extension.ipynb` |

Design decisions are documented in [`docs/design/model_design.md`](docs/design/model_design.md).

## Results (test set, 200 comments, mean ± std over seeds 42, 7, 123)
| Model | Accuracy | Cohen's κ |
|---|---|---|
| Baseline | 0.500 | 0.00 |
| Vanilla RNN (tuned) | 0.597 ± 0.047 | 0.19 |
| LSTM (tuned) | 0.725 ± 0.033 | 0.45 |
| Dense (tuned) | 0.742 ± 0.014 | 0.48 |
| DistilBERT (sigmoid head) | 0.858 ± 0.016 | 0.72 |

Metrics are stored in `outputs/metrics/`, the tuning log in `logs/training_logs.txt`.

## Repository structure
```
CED-III-IT2-JFCR-SMT/
├── data/
│   ├── raw/                          # Original GoEmotions files (train/dev/test .tsv, emotions.txt,
│   │                                 #   sentiment_mapping.json)
│   ├── processed/
│   │   ├── goemotions_binary_1000.csv  # Balanced dataset: 500 positive + 500 negative
│   │   ├── train.csv                   # 800 comments (validation is taken from here)
│   │   └── test.csv                    # 200 comments, never used for tuning
│   └── README.md                     # Source, columns and construction rules
├── notebooks/
│   ├── 01_eda.ipynb                  # Class balance, comment length, negations
│   ├── 02_baseline_model.ipynb       # DummyClassifier (most frequent, stratified)
│   ├── 03_dense_rnn_lstm.ipynb       # Training, tuning, seed stability, comparison, pre-conclusions
│   ├── 04_transformer_extension.ipynb  # DistilBERT fine-tuning (Colab, GPU)
│   └── 05_error_analysis.ipynb       # Confusion matrices, shared errors, negation / short / irony patterns
├── src/
│   ├── preprocessing.py              # Load GoEmotions, assign sentiment, build and split the dataset,
│   │                                 #   clean_text() (keeps negations)
│   ├── models.py                     # TextVectorization + builders for Dense, RNN and LSTM
│   ├── train.py                      # Validation split, training with early stopping, predictions
│   ├── evaluate.py                   # Accuracy, precision, recall, F1, Cohen's κ, confusion matrix
│   └── visualize.py                  # Plotting helpers (class balance, length, curves, comparison, confusion)
├── outputs/
│   ├── figures/                      # class_balance, length_by_sentiment, learning_curves,
│   │                                 #   model_comparison
│   ├── metrics/                      # One JSON per model (baseline, first run, tuned, DistilBERT)
│   ├── error_analysis/               # Test predictions per model and error rates per pattern (notebook 05)
│   └── saved_models/                 # Empty on purpose: scratch models retrain in seconds, DistilBERT weights exceed GitHub limit
├── docs/
│   ├── report.pdf                    # Final written report (English)
│   ├── presentation.pdf              # Final presentation
│   ├── references.bib                # Bibliography of the report
│   ├── design/
│   │   └── model_design.md           # Architecture and design decisions of each model
│   └── report_sections/              # Markdown sources of the report
│       ├── 01_intro_data_eda.md      # Introduction, dataset, preprocessing, EDA
│       ├── 02_models_results.md      # Models, results, comparison, conclusions
│       ├── 03_error_analysis.md      # Error analysis and limitations
│       └── 04_turing_machine_discussion.md  # Models vs automata and Turing Machines
├── prompts/
│   ├── prompt_logs.txt               # Generative AI usage in the assignment
│   └── AIGen_Interactions.md         # Detailed AI interactions and what we changed
├── logs/
│   ├── training_logs.txt             # Every run of the hyperparameter search
│   └── experiment_notes.md           # Dated notes: first run, tuning, seeds, DistilBERT
├── requirements.txt
└── README.md
```

### How the pieces connect
1. `src/preprocessing.py` reads `data/raw/` and writes the balanced dataset and the split to `data/processed/`.
2. The notebooks import the functions in `src/`, so the same code builds, trains and evaluates every model.
3. Each notebook saves its metrics to `outputs/metrics/` and its figures to `outputs/figures/`;
   `03_dense_rnn_lstm.ipynb` loads all the metric files to compare the models side by side.
4. Decisions and experiments are written down in `docs/design/model_design.md` and `logs/`.

## Pipeline
| Step | What happens | Where |
|---|---|---|
| 1. Sentiment mapping | Each of the 27 emotions is mapped to positive or negative; a comment is kept only if all its labels agree | `src/preprocessing.py` |
| 2. Cleaning | Remove `[NAME]`, lowercase, `n't → not`, keep letters, remove stopwords except *no, nor, not, never* | `clean_text()` |
| 3. Vectorization | Vocabulary of 3,000 tokens learned on train only; every comment becomes 20 ids (padded and masked) | `src/models.py` |
| 4. Training | Adam, binary cross-entropy, dropout 0.3, early stopping on validation loss (patience 3) | `src/train.py` |
| 5. Tuning | Grid of hidden units {16, 32, 64} × batch {16, 32}; best config repeated with seeds 42, 7, 123 | notebook 03 |
| 6. Evaluation | Accuracy, precision, recall, F1 and Cohen's κ on the 200 test comments | `src/evaluate.py` |

## How to run
1. Install the dependencies (Python 3.10+):
   ```bash
   pip install -r requirements.txt
   ```
2. Build the balanced dataset (writes `data/processed/`):
   ```bash
   python -m src.preprocessing
   ```
3. Run the notebooks in order from the repository root:
   `01_eda` → `02_baseline_model` → `03_dense_rnn_lstm` → `05_error_analysis`.
4. `04_transformer_extension` needs `transformers` and a GPU; we ran it on Google Colab (T4). Upload
   `data/processed/train.csv` and `test.csv` when asked and copy the downloaded `distilbert.json` and
   `distilbert_seeds.json` to `outputs/metrics/`.

## Error analysis (notebook 05)
- The RNN leans towards positive (58 false positives vs 12 false negatives), the LSTM towards negative (12 vs 36) and
  the Dense network is the most balanced (28 vs 22).
- 14 of the 200 test comments are misclassified by all three models; most depend on tone or context.
- Negations raise the error of the Dense network (24 % → 29 %) but not of the LSTM; short comments and irony markers
  (*lol, great, sure*) are the LSTM's weakest cases (35 % and 42 % error).

## Status
Done: dataset, EDA, baseline, Dense / RNN / LSTM with tuning and seed stability, DistilBERT (sigmoid output),
error analysis, Turing Machine discussion, report sections in `docs/report_sections/`.
Final deliverables: report in `docs/report.pdf` and presentation in `docs/presentation.pdf`.
