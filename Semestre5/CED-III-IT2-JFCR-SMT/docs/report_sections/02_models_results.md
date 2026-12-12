## Models and training

All recurrent and dense models share the same input pipeline: each cleaned comment becomes 20 token ids (vocabulary of 3,000 tokens learned on the training set, padding masked) and passes through a trainable embedding layer of dimension 32. All of them end in one sigmoid unit and are trained with Adam, binary cross-entropy, dropout 0.3 and early stopping on the validation loss (patience 3, best weights restored).

| Model | Architecture after the embedding | Parameters |
|---|---|---|
| DummyClassifier | Most frequent class / stratified random guess | – |
| Dense | Global average pooling → Dense (ReLU) → Dropout → Dense(1, sigmoid) | 96.5 k |
| Vanilla RNN | SimpleRNN → Dropout → Dense(1, sigmoid) | 98.1 k |
| LSTM | LSTM → Dropout → Dense(1, sigmoid) | 104.4 k |
| DistilBERT | 6 Transformer blocks (768 d, 12 heads) → [CLS] → Linear(1) → sigmoid | 67 M |

**Tuning.** For Dense, RNN and LSTM we ran a grid over hidden units {16, 32, 64} × batch size {16, 32} (up to 30 epochs with early stopping) and selected the configuration with the best validation accuracy: Dense 32 units / batch 32, RNN 16 / 16, LSTM 64 / 32. The selected configuration was retrained with seeds 42, 7 and 123 to measure its stability. DistilBERT (`distilbert-base-uncased`, raw text, 64 WordPiece tokens) was fine-tuned for 3 epochs with learning rate 2e-5 and batch 16 on a Colab T4 GPU, with the same three seeds. Following the professor's feedback, its output was changed from two softmax units to one sigmoid unit with `BCEWithLogitsLoss`; for two classes both heads are equivalent (softmax(z)₁ = σ(z₁ − z₀)), and the change makes all models end in the same layer and loss.

## Results

Test set of 200 comments (100 per class), mean ± standard deviation over three seeds:

| Model | Accuracy | F1 | Cohen's κ |
|---|---|---|---|
| Baseline (most frequent / stratified) | 0.500 | 0.000 / 0.505 | 0.00 |
| Vanilla RNN | 0.597 ± 0.047 | 0.643 ± 0.063 | 0.19 ± 0.10 |
| LSTM | 0.725 ± 0.033 | 0.685 ± 0.077 | 0.45 ± 0.07 |
| Dense | 0.742 ± 0.014 | 0.758 ± 0.001 | 0.48 ± 0.03 |
| DistilBERT | **0.858 ± 0.016** | **0.855 ± 0.021** | **0.72 ± 0.03** |

With seed 42 the precision/recall pairs are: Dense 0.74 / 0.78, RNN 0.60 / 0.88, LSTM 0.84 / 0.64 and DistilBERT 0.87 / 0.87.

## Comparative analysis

- **Performance.** Every neural model beats the 50 % baseline. Tuning improved all three from-scratch models (first run: Dense 0.745, RNN 0.545, LSTM 0.655 accuracy). The LSTM gains the most from tuning, but the Dense network is still slightly better and much more stable; the difference between them (0.017) is smaller than the LSTM's variation between seeds, so they are statistically close. DistilBERT is about 12 points above both, a gap far larger than any seed variation.
- **Training vs test.** In the first run the Dense network reached 0.99 training accuracy against 0.74 on validation, a clear sign of overfitting on 720 comments; the RNN (0.79 vs 0.61) and the LSTM (0.90 vs 0.70) stopped earlier (best epochs 2–3). Early stopping and dropout limit this, but the small dataset remains the main constraint.
- **Training complexity.** The three from-scratch models have about 100 k parameters and train in about 3 seconds on a CPU. DistilBERT has 67 M parameters, needs a GPU and takes several minutes per seed, but it reuses knowledge learned in pre-training on large English corpora, which a 1,000-comment dataset cannot provide.
- **Interpretability.** The Dense network is the easiest to inspect: its prediction depends on the average of word embeddings, so the contribution of each word can be traced. The RNN and LSTM keep their information in a hidden state that is hard to read directly, although the gates of the LSTM have a clear role (keep, forget, output). DistilBERT is the least interpretable; attention weights show which tokens each position looks at, but they are not a full explanation of the decision.
- **Attention vs recurrence.** The RNN and LSTM read left to right with a fixed-size memory, so information from early tokens must survive many updates (vanishing gradient in the RNN). Self-attention lets every token look at every other token directly, so a negation can modify a word regardless of the distance between them. Together with pre-training, this explains why DistilBERT handles negation and contrast better.
- **Best model.** DistilBERT is the best model in accuracy, F1 and κ, with balanced precision and recall. Among the models trained from scratch, the Dense network is the best choice for this dataset: it matches the LSTM, is more stable and is cheaper and easier to interpret. With comments of 6–7 tokens after cleaning, word order adds less than the extra parameters of the recurrent models cost.

## Conclusions and future work

1. On short, informal comments with only 1,000 examples, the amount of prior knowledge matters more than the way the sequence is read: a pre-trained Transformer clearly outperforms every model trained from scratch.
2. Word order helps only when the model can use it. The vanilla RNN loses information and is the weakest and least stable model; the LSTM recovers most of the gap thanks to its gates and is not affected by negations (notebook 05), but it struggles with very short comments and ironic markers.
3. Changing DistilBERT's softmax head to a sigmoid head did not change its performance (0.865 vs 0.870 with seed 42), as expected from the equivalence of both heads in a binary task.
4. The remaining errors come mostly from irony and context-dependent comments, where the sentiment is not written in the words themselves.

**Future work:** use a larger sample of GoEmotions or data augmentation to reduce overfitting; try pre-trained word embeddings (GloVe, fastText) and bidirectional LSTMs; keep stopwords for the recurrent models, since many short comments lose most of their tokens; tune DistilBERT's learning rate and number of epochs; and extend the task to the ambiguous and mixed comments with a multi-class or multi-label setting.

## References

- Demszky, D., Movshovitz-Attias, D., Ko, J., Cowen, A., Nemade, G., & Ravi, S. (2020). GoEmotions: A dataset of fine-grained emotions. *Proceedings of ACL 2020*, 4040–4054.
- Hochreiter, S., & Schmidhuber, J. (1997). Long short-term memory. *Neural Computation*, 9(8), 1735–1780.
- Vaswani, A., et al. (2017). Attention is all you need. *Advances in Neural Information Processing Systems 30*.
- Sanh, V., Debut, L., Chaumond, J., & Wolf, T. (2019). DistilBERT, a distilled version of BERT: smaller, faster, cheaper and lighter. arXiv:1910.01108.
- Siegelmann, H. T., & Sontag, E. D. (1995). On the computational power of neural nets. *Journal of Computer and System Sciences*, 50(1), 132–150.
- Weiss, G., Goldberg, Y., & Yahav, E. (2018). On the practical computational power of finite precision RNNs for language recognition. *ACL 2018*.
- Pérez, J., Marinković, J., & Barceló, P. (2019). On the Turing completeness of modern neural network architectures. *ICLR 2019*.
- Sipser, M. (2012). *Introduction to the Theory of Computation* (3rd ed.). Cengage.
