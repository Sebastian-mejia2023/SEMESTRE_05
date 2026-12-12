# Data

## Source
**GoEmotions** (Demszky et al., 2020) – Reddit comments labelled with 27 emotions + neutral.
We use the authors' filtered version (`train.tsv`, `dev.tsv`, `test.tsv`), where at least two raters agreed,
together with `emotions.txt` and the official `sentiment_mapping.json`.
Repository: https://github.com/google-research/google-research/tree/master/goemotions

## `raw/`
| File | Content |
|---|---|
| `train.tsv`, `dev.tsv`, `test.tsv` | `text` · `emotion_ids` (comma-separated) · `comment_id`, no header – 54,263 rows in total |
| `emotions.txt` | The 28 label names; an emotion ID is its position in this list |
| `sentiment_mapping.json` | Official grouping of emotions into positive / negative / ambiguous |

## `processed/`
Generated with `python -m src.preprocessing` (seed 42).

| File | Rows | Content |
|---|---|---|
| `goemotions_binary_1000.csv` | 1,000 | Balanced sample: 500 positive, 500 negative |
| `train.csv` | 800 | 400 / 400, stratified |
| `test.csv` | 200 | 100 / 100, stratified – used only for the final evaluation |

Columns: `comment_id`, `text` (original), `clean` (preprocessed), `sentiment`, `label` (1 = positive, 0 = negative),
`emotion_ids`, `source_split`.

## Construction rules
1. The three original files are joined; the assignment asks for one 1,000-comment sample and its own split.
2. A comment is kept only if **all** its emotions are positive or **all** are negative.
3. Duplicates (same text ignoring case and extra spaces) are removed before sampling; texts labelled with both
   sentiments are removed entirely.
4. 500 comments per class are sampled with `random_state=42`.
5. Text cleaning: lowercase, negative contractions expanded (*n't* → *not*), `[NAME]`/`[RELIGION]`, punctuation and
   numbers removed, NLTK English stopwords removed **except** *no, nor, not, never*.
