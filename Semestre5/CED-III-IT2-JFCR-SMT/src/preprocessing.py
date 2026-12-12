import json
import os
import re

import pandas as pd
from sklearn.model_selection import train_test_split

SEED = 42
COLUMNS = ["text", "emotion_ids", "comment_id"]
NEGATIONS = {"no", "nor", "not", "never"}


def load_goemotions(data_dir="data/raw"):
    parts = []
    for split in ["train", "dev", "test"]:
        part = pd.read_csv(os.path.join(data_dir, f"{split}.tsv"), sep="\t", header=None,
                           names=COLUMNS, dtype=str, keep_default_na=False)
        part["source_split"] = split
        parts.append(part)
    df = pd.concat(parts, ignore_index=True)

    with open(os.path.join(data_dir, "emotions.txt")) as f:
        emotions = f.read().split()
    with open(os.path.join(data_dir, "sentiment_mapping.json")) as f:
        mapping = json.load(f)
    group = {emotion: g for g, names in mapping.items() for emotion in names}
    return df, emotions, group


def assign_sentiment(emotion_ids, emotions, group):
    groups = set()
    for i in emotion_ids.split(","):
        if not 0 <= int(i) < len(emotions):
            raise ValueError(f"Invalid emotion id: {i}")
        groups.add(group.get(emotions[int(i)], "neutral"))
    return groups.pop() if len(groups) == 1 else "mixed"


def build_dataset(data_dir="data/raw", n_per_class=500, seed=SEED):
    df, emotions, group = load_goemotions(data_dir)
    df["sentiment"] = df["emotion_ids"].apply(lambda ids: assign_sentiment(ids, emotions, group))

    data = df[df["sentiment"].isin(["positive", "negative"])].copy()

    data["key"] = data["text"].str.lower().str.split().str.join(" ")
    n_sentiments = data.groupby("key")["sentiment"].nunique()
    contradictory = n_sentiments[n_sentiments > 1].index
    data = data[~data["key"].isin(contradictory)].drop_duplicates(subset="key")

    sample = (data.groupby("sentiment").sample(n=n_per_class, random_state=seed)
                  .sample(frac=1, random_state=seed)
                  .reset_index(drop=True))
    sample["label"] = (sample["sentiment"] == "positive").astype(int)
    return sample.drop(columns="key")


def _load_stopwords():
    import nltk
    nltk.download("stopwords", quiet=True)
    from nltk.corpus import stopwords
    return set(stopwords.words("english")) - NEGATIONS


STOPWORDS = _load_stopwords()


def clean_text(text):
    text = text.replace("[NAME]", " ").replace("[RELIGION]", " ")
    text = text.lower().replace("’", "'")
    text = text.replace("can't", "can not").replace("won't", "will not").replace("n't", " not")
    text = re.sub(r"[^a-z\s]", " ", text)
    words = [w for w in text.split() if w not in STOPWORDS]
    return " ".join(words)


def split_dataset(df, test_size=0.2, seed=SEED):
    return train_test_split(df, test_size=test_size, random_state=seed, stratify=df["label"])


if __name__ == "__main__":
    dataset = build_dataset()
    dataset["clean"] = dataset["text"].apply(clean_text)
    train_df, test_df = split_dataset(dataset)

    out_dir = "data/processed"
    os.makedirs(out_dir, exist_ok=True)
    columns = ["comment_id", "text", "clean", "sentiment", "label", "emotion_ids", "source_split"]
    dataset[columns].to_csv(os.path.join(out_dir, "goemotions_binary_1000.csv"), index=False)
    train_df[columns].to_csv(os.path.join(out_dir, "train.csv"), index=False)
    test_df[columns].to_csv(os.path.join(out_dir, "test.csv"), index=False)

    print("Dataset:", len(dataset), dataset["sentiment"].value_counts().to_dict())
    print("Train:", len(train_df), "| Test:", len(test_df))
    print("Saved to", out_dir)
