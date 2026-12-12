# Model Design

Four models are compared on the same balanced dataset (800 train / 200 test, `data/processed/`) against the
`DummyClassifier` baseline. The Dense, RNN and LSTM networks are defined in `src/models.py`; DistilBERT is in
`notebooks/04_transformer_extension.ipynb`.

## Common setup (Dense, RNN, LSTM)

| Element | Choice | Reason |
|---|---|---|
| Input | `clean` column (preprocessed text) | Stopwords removed, negations kept |
| Vectorization | `TextVectorization`, vocabulary learned **from train only** | Avoids information from the test set leaking into the model |
| Vocabulary size | 3,000 tokens (train has 2,315) | Keeps every training word; unseen test words become `[UNK]` |
| Sequence length | 20 tokens | Longest cleaned training comment has 18 tokens, 95th percentile is 13 → no comment is truncated |
| Embedding | 32 dimensions, `mask_zero=True` | Small dataset → small embedding; masking makes the models ignore the padding zeros |
| Output | 1 neuron, sigmoid | Probability of *positive*; threshold 0.5 |
| Loss / optimizer | Binary cross-entropy / Adam | Standard for binary classification |
| Regularization | Dropout 0.3 | Only 800 training comments → high risk of overfitting |
| Validation | 10 % of train | The test set is never used for tuning |
| Reproducibility | `SEED = 42` (`tf.keras.utils.set_random_seed`) | Same initial weights in every run |

All three models start from **random weights**: they learn the vocabulary and the task from the 800 comments only.

## 1. Dense network

```
Embedding(3000, 32) → GlobalAveragePooling1D → Dense(16, ReLU) → Dropout(0.3) → Dense(1, sigmoid)
```

- **How it reads:** averages the embeddings of the words in the comment, so it sees a *bag of words*:
  "not good, it was bad" and "not bad, it was good" produce the same input.
- **Memory:** none — it has no notion of order or sequence.
- **Parameters:** ≈ 96.5 k (most of them in the embedding).
- **Expected behaviour:** a strong, fast reference when single words carry the sentiment; weaker with negation
  and irony.

## 2. Vanilla RNN

```
Embedding(3000, 32) → SimpleRNN(32) → Dropout(0.3) → Dense(1, sigmoid)
```

- **How it reads:** word by word, left to right, updating a hidden state of 32 numbers:
  `h_t = tanh(W·x_t + U·h_{t-1} + b)`.
- **Memory:** fixed-size and short; information from early words fades (vanishing gradient).
- **Parameters:** ≈ 98.1 k.
- **Expected behaviour:** can use word order (*not* before *good*); since comments are short (≤ 18 tokens after
  cleaning), the vanishing gradient should matter less than in long texts.

## 3. LSTM

```
Embedding(3000, 32) → LSTM(32) → Dropout(0.3) → Dense(1, sigmoid)
```

- **How it reads:** like the RNN, but with a cell state controlled by three gates (forget, input, output) that
  learn what to keep, overwrite and use.
- **Memory:** fixed-size but long-lasting; designed to carry information across many steps.
- **Parameters:** ≈ 104.4 k (4× the recurrent weights of the RNN, one set per gate plus the candidate).
- **Expected behaviour:** at least as good as the RNN; on these short comments its advantage may be small.

## 4. Transformer – DistilBERT (extension)

```
distilbert-base-uncased (pre-trained, 6 layers, ≈ 66 M parameters) → linear layer with 1 output → sigmoid
```

| Element | Choice | Reason |
|---|---|---|
| Input | Original `text` (not cleaned) | Pre-trained on natural English with stopwords and punctuation |
| Tokenizer | DistilBERT's own (WordPiece), `max_length=64` | Its vocabulary matches its pre-trained weights; rare words are split into known pieces |
| Output | 1 unit + sigmoid, binary cross-entropy (`BCEWithLogitsLoss`) | Binary task; same output and loss as the Dense, RNN and LSTM networks (see below) |
| Training | Fine-tuning, 3 epochs, learning rate 2e-5, batch 16, seeds 42 / 7 / 123 | Standard fine-tuning settings for small datasets; same seeds as the other models |
| Validation | 10 % of train | Same protocol as the other models |
| Hardware | Google Colab GPU | Too slow on CPU |

- **How it reads:** the whole comment at once; **self-attention** lets every token look directly at every other
  token, so *good* can attend to *not* regardless of the distance.
- **Key difference:** it starts from pre-trained weights (knowledge of English from large corpora), while the other
  three models start from scratch.
- **Expected behaviour:** best performance, at a much higher computational cost.

### Change of output layer: softmax → sigmoid (2026-11-26)

The first version used the default Hugging Face head (`num_labels=2`): two outputs, softmax and categorical
cross-entropy. In the follow-up session the professor pointed out that softmax is intended for multi-class problems,
so we replaced it with one output unit, a sigmoid and binary cross-entropy (`num_labels=1` and a `Trainer` subclass
that uses `BCEWithLogitsLoss`, since with one label Hugging Face would otherwise use a regression loss).

For two classes the two heads are mathematically equivalent, because
P(positive) = e^z1 / (e^z0 + e^z1) = σ(z1 − z0). The sigmoid head is still preferred: it matches the binary nature
of the task, has one output instead of two, and makes all four models end in the same layer and loss, so the
comparison between them is fair.

## Summary

| Model | Reads order? | Memory | Starts from | Parameters |
|---|---|---|---|---|
| Baseline | No | None | – | 0 |
| Dense | No | None | Random weights | ≈ 96.5 k |
| RNN | Yes, sequentially | Short, fixed-size hidden state | Random weights | ≈ 98.1 k |
| LSTM | Yes, sequentially | Long, gated cell state | Random weights | ≈ 104.4 k |
| DistilBERT | Yes, all at once (attention) | Whole sequence visible | Pre-trained weights | ≈ 66 M |

**Link with Turing Machines (to develop in the report):** the RNN and LSTM process the input left to right with a
fixed-size state, like a finite automaton reading a string; the Transformer can access any position of its input at
any time, closer to a Turing Machine head that can move over the whole tape.

## Hyperparameters to tune (next stage)

| Model | Hyperparameters | Values to try |
|---|---|---|
| Dense, RNN, LSTM | Hidden units | 16, 32, 64 |
| Dense, RNN, LSTM | Epochs (with early stopping on validation loss) | up to 20 |
| Dense, RNN, LSTM | Batch size | 16, 32 |
| DistilBERT | Learning rate, epochs | 2e-5 / 5e-5, 2–4 |
