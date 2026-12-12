"""Plotting helpers shared by the notebooks (EDA, training curves, model comparison, confusion matrices)."""
import os

import matplotlib.pyplot as plt
import numpy as np

COLORS = {"negative": "#8C8C8C", "positive": "#2F6F5E"}
FIG_DIR = "outputs/figures"


def _save(fig, name, out_dir=FIG_DIR):
    """Save a figure as outputs/figures/<name>.png when a name is given."""
    if name:
        os.makedirs(out_dir, exist_ok=True)
        fig.savefig(os.path.join(out_dir, f"{name}.png"), dpi=150, bbox_inches="tight")


def plot_class_balance(labels, name=None):
    """Bar chart with the number of comments per sentiment."""
    values, counts = np.unique(labels, return_counts=True)
    fig, ax = plt.subplots(figsize=(4, 3))
    ax.bar([str(v) for v in values], counts, color=[COLORS.get(str(v), "#2F6F5E") for v in values])
    for i, c in enumerate(counts):
        ax.text(i, c, str(c), ha="center", va="bottom")
    ax.set_ylabel("comments")
    ax.set_title("Class balance")
    _save(fig, name)
    return fig


def plot_length_by_sentiment(df, length_col="n_words", label_col="sentiment", name=None):
    """Overlapping histograms of comment length (in words) for each sentiment."""
    fig, ax = plt.subplots(figsize=(6, 3.5))
    for s, color in COLORS.items():
        ax.hist(df.loc[df[label_col] == s, length_col], bins=range(0, 32, 2), alpha=0.6, label=s, color=color)
    ax.set_xlabel("words per comment")
    ax.set_ylabel("comments")
    ax.legend(frameon=False)
    _save(fig, name)
    return fig


def plot_learning_curves(histories, name=None):
    """Training and validation loss per epoch for each model. histories = {model_name: keras History}."""
    fig, axes = plt.subplots(1, len(histories), figsize=(4 * len(histories), 3), squeeze=False)
    for ax, (model_name, history) in zip(axes[0], histories.items()):
        h = history.history if hasattr(history, "history") else history
        ax.plot(h["loss"], label="train", color="#8C8C8C")
        ax.plot(h["val_loss"], label="validation", color="#2F6F5E")
        ax.set_title(model_name.upper())
        ax.set_xlabel("epoch")
        ax.set_ylabel("loss")
        ax.legend(frameon=False)
    fig.tight_layout()
    _save(fig, name)
    return fig


def plot_model_comparison(results, metric="accuracy", errors=None, name=None):
    """Bar chart of one metric per model. results = {model: value}; errors = {model: std} (optional)."""
    models = list(results)
    values = [results[m] for m in models]
    yerr = [errors.get(m, 0) for m in models] if errors else None
    fig, ax = plt.subplots(figsize=(1.4 * len(models) + 2, 3.5))
    ax.bar(models, values, yerr=yerr, capsize=4, color="#2F6F5E")
    for i, v in enumerate(values):
        ax.text(i, v + 0.01, f"{v:.3f}", ha="center", va="bottom")
    ax.set_ylim(0, 1)
    ax.set_ylabel(metric)
    ax.set_title(f"Test {metric} by model")
    _save(fig, name)
    return fig


def plot_confusion(cm, title="", ax=None, name=None):
    """Draw a 2x2 confusion matrix (rows = true label, columns = predicted label)."""
    fig = None
    if ax is None:
        fig, ax = plt.subplots(figsize=(3.5, 3.2))
    ax.imshow(cm, cmap="Greens")
    for i in range(2):
        for j in range(2):
            ax.text(j, i, int(cm[i][j]), ha="center", va="center", fontsize=13)
    ax.set_xticks([0, 1], ["negative", "positive"])
    ax.set_yticks([0, 1], ["negative", "positive"])
    ax.set_xlabel("predicted")
    ax.set_ylabel("true")
    ax.set_title(title)
    if fig is not None:
        _save(fig, name)
    return ax
