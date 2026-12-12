# Neural networks and Turing Machines

This note connects the four models of the project with the computation models seen in the course
(finite automata and Turing Machines). It is the basis of the corresponding section of the report.

## 1. Sentiment classification as a language problem

Let Σ be the vocabulary (3,000 tokens for Dense/RNN/LSTM, 30,522 WordPiece tokens for DistilBERT) and let a
comment be a string w ∈ Σ*. Binary sentiment classification can be written as deciding membership in a language

L_pos = { w ∈ Σ* : w expresses positive sentiment }.

Each trained model computes a total function f : Σ* → {0, 1}: it always produces an answer after a fixed number of
operations, so it behaves like a **decider** (a Turing Machine that halts on every input). The difference with the
course examples is that L_pos is not defined by a grammar or a formal rule: it is defined only by human labels, it is
ambiguous (irony, context) and the models only **approximate** it. The error analysis in notebook 05 shows exactly
the strings where that approximation fails.

## 2. Each model seen as a machine

| Model | How it reads the string | Closest course model |
|---|---|---|
| Dense | Averages the embeddings: order is lost, only the multiset of tokens matters | A function of the token counts; no notion of sequence |
| RNN | Reads left to right, h_t = f(h_{t-1}, x_t) | Finite automaton: δ(q, a) → q', with h_t as the state |
| LSTM | Same, with gates that keep or forget information in the cell state | Finite automaton with a richer state; in practice it can count |
| DistilBERT | Self-attention lets every token look at every other token, in 6 fixed layers | A machine with random access to the whole tape, but a fixed number of steps |

- **RNN and LSTM as automata.** The update h_t = f(h_{t-1}, x_t) has the same shape as the transition function of a
  DFA: the hidden state plays the role of the current state and the token is the input symbol. With finite precision
  (32-bit floats) the number of possible states is finite, so the trained network is, formally, a (very large)
  finite automaton. The vanishing gradient of the SimpleRNN means that in practice it "forgets" early symbols, while
  the LSTM gates allow it to keep information such as a negation seen several tokens before.
- **Theoretical power.** Siegelmann and Sontag (1995) proved that an RNN with rational weights of unbounded precision
  and unbounded running time can simulate any Turing Machine. Weiss, Goldberg and Yahav (2018) showed that under
  finite precision this power disappears, but LSTMs can still implement counters (for example, recognising aⁿbⁿ),
  which the SimpleRNN cannot do reliably.
- **Transformers.** Attention gives each layer access to every position of the input, similar to a head that can
  move to any cell of the tape. Pérez, Marinković and Barceló (2019) showed that Transformers are Turing complete when
  they may generate outputs step by step with arbitrary precision. Our classifier does not use that loop: it applies
  6 layers once and reads the [CLS] vector, so the number of computation steps is fixed.

## 3. What this means for our project

1. **All four models are inside what a Turing Machine can compute** (Church–Turing thesis): each one is a finite
   sequence of arithmetic operations that always halts.
2. **Our inputs are bounded.** Comments are cut to 20 tokens (64 for DistilBERT), so the set of possible inputs is
   finite and, in theory, even a finite automaton could represent any classifier over them. The differences we
   measured (RNN 0.60, LSTM 0.73, Dense 0.74, DistilBERT 0.87 accuracy) do not come from computational power but from
   **how well each architecture learns and generalises** from 720 training comments.
3. **Order and memory explain part of the ranking.** The SimpleRNN behaves like an automaton that loses its memory,
   which matches its low accuracy. The LSTM keeps negations better than the Dense model (notebook 05), which is
   order-blind. DistilBERT combines access to the whole sentence with knowledge pre-trained on large corpora.
4. **The remaining errors are not a computability problem.** Irony and context-dependent comments are hard because
   the target language L_pos is not precisely defined, not because the machine lacks power.

## References
- Siegelmann, H. T., & Sontag, E. D. (1995). On the computational power of neural nets. *Journal of Computer and
  System Sciences*, 50(1), 132–150.
- Weiss, G., Goldberg, Y., & Yahav, E. (2018). On the practical computational power of finite precision RNNs for
  language recognition. *ACL 2018*.
- Pérez, J., Marinković, J., & Barceló, P. (2019). On the Turing completeness of modern neural network
  architectures. *ICLR 2019*.
- Sipser, M. (2012). *Introduction to the Theory of Computation* (3rd ed.). Cengage.
