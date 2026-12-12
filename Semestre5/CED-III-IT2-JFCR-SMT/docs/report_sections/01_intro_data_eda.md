## Introduction

Sentiment analysis classifies a text by the attitude it expresses. In this project we classify Reddit comments from the GoEmotions dataset as positive or negative and compare four neural architectures that read text in different ways: a Dense network that ignores word order, a vanilla RNN and an LSTM that read the comment word by word, and a pre-trained Transformer (DistilBERT) that attends to the whole sentence at once. The goal is to measure how much each way of reading the text helps on short, informal comments, to understand where the models fail, and to relate them to the computation models seen in the course.

## Dataset

GoEmotions (Demszky et al., 2020) contains 54,263 Reddit comments labelled with 27 emotions plus neutral. We use the authors' filtered version, where at least two raters agreed. Since the task is binary sentiment, each emotion is mapped to positive, negative or ambiguous with the official `sentiment_mapping.json`, and a comment is kept only if all its emotions belong to the same group. Neutral, ambiguous and mixed comments are discarded, which leaves 29,237 eligible comments (19,020 positive and 10,217 negative).

The eligible comments are imbalanced (about 65 % positive), so a model that always answers "positive" would already reach 65 % accuracy. We therefore remove duplicates and contradictory texts and sample 500 comments per class (`random_state=42`). The 1,000 comments are split 80/20 with stratification into 800 for training and 200 for testing; 10 % of the training set is used for validation. The test set is used only for the final evaluation.

## Preprocessing

The Dense, RNN and LSTM models use a cleaned version of the text (`clean_text` in `src/preprocessing.py`):

1. Lowercase, so *Great* and *great* are the same word.
2. Expand negative contractions (*didn't* → *did not*).
3. Remove the masked tokens `[NAME]` and `[RELIGION]`, punctuation and numbers.
4. Remove NLTK English stopwords **except** *no, nor, not, never*, because negation changes the sentiment.

The cleaned text is converted into sequences of 20 token ids with a vocabulary of 3,000 tokens learned only on the training set; shorter comments are padded and the padding is masked. DistilBERT uses the original text with its own WordPiece tokenizer (maximum 64 tokens), because it was pre-trained on raw text.

## Exploratory data analysis

- **Class balance.** The sample is 50/50 by construction, so the reference accuracy of a random guess or a majority-class baseline is 50 %.
- **Length.** Comments are short: the median is 12–13 words and the maximum 29, with similar distributions in both classes, so length does not reveal the sentiment. After cleaning, comments keep about 6–7 words on average and the longest has 18 tokens, so a sequence length of 20 keeps every comment complete.
- **Negations.** 39 % of negative and 16 % of positive comments contain a negation after cleaning. Negation appears in both classes, so it is not a cue by itself: what matters is the word it modifies (*not good* vs *not bad*), which favours models that consider word order.
- **Difficult examples.** Some comments contain positive words but are negative because of contrast ("Show him how hilarious season 1 and 2 is. Then show him how incredibly stupid the rest of the series is."), and others are positive without any explicit sentiment word ("I did it. Lol."). These cases anticipate the errors analysed later.
