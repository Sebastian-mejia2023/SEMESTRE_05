## Error analysis

We retrained the tuned Dense (32 units, batch 32), RNN (16, 16) and LSTM (64, 32) models with seed 42 and inspected their predictions on the 200 test comments (notebook 05).

**Type of error.** The models fail in different directions. The RNN leans towards the positive class (58 false positives vs 12 false negatives; recall 0.88, precision 0.60), the LSTM leans towards the negative class (12 false positives vs 36 false negatives; precision 0.84) and the Dense model is the most balanced (28 vs 22).

**Shared errors.** 94 comments are correct for all three models and 14 are wrong for all three. The shared errors depend on tone or context rather than on individual words, for example "Oh there's still bugs? Weird" or "Glad I'm not the only one".

**Patterns.**

| Pattern | Comments | Dense error (in / out) | RNN error (in / out) | LSTM error (in / out) |
|---|---|---|---|---|
| Negation | 42 | 0.29 / 0.24 | 0.26 / 0.37 | 0.24 / 0.24 |
| Short (≤3 tokens) | 43 | 0.26 / 0.25 | 0.40 / 0.34 | 0.35 / 0.21 |
| Irony markers | 24 | 0.29 / 0.24 | 0.29 / 0.36 | 0.42 / 0.22 |

- Negation raises the Dense model's error, as expected for a bag-of-words model that ignores word order, while the LSTM is not affected.
- Short comments hurt the sequence models most: after stopword removal there is almost no signal left.
- Irony markers (lol, great, sure, wow...) are the LSTM's clearest weakness: these words usually appear in positive comments, so sarcastic uses are misread.

## Limitations

- The patterns are keyword rules; irony in particular is only a proxy.
- Groups are small (24 to 43 comments) and only seed 42 is analysed, so differences of a few points are not conclusive.
- The test set has 200 comments and the dataset is a balanced 1,000-comment sample of GoEmotions; ambiguous emotions were excluded, which simplifies the task.
- Stopword removal deletes words that carry sentiment in short comments.
- A fixed sequence length of 20 tokens and a 3,000-word vocabulary limit what the models can see.
