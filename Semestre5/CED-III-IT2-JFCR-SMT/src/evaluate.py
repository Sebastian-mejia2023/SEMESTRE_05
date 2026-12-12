"""Evaluation metrics shared by all models."""
import json
import os

from sklearn.metrics import (accuracy_score, cohen_kappa_score, confusion_matrix, f1_score,
                             precision_score, recall_score)


def evaluate(y_true, y_pred):
    """Return accuracy, precision, recall, F1 and Cohen's kappa for binary predictions."""
    return {
        "accuracy": accuracy_score(y_true, y_pred),
        "precision": precision_score(y_true, y_pred, zero_division=0),
        "recall": recall_score(y_true, y_pred, zero_division=0),
        "f1": f1_score(y_true, y_pred, zero_division=0),
        "kappa": cohen_kappa_score(y_true, y_pred),
    }


def confusion(y_true, y_pred):
    """Return the confusion matrix with rows = true label and columns = predicted label."""
    return confusion_matrix(y_true, y_pred, labels=[0, 1])


def save_metrics(metrics, name, out_dir="outputs/metrics"):
    """Save a metrics dictionary as outputs/metrics/<name>.json."""
    os.makedirs(out_dir, exist_ok=True)
    with open(os.path.join(out_dir, f"{name}.json"), "w") as f:
        json.dump({k: round(float(v), 4) for k, v in metrics.items()}, f, indent=2)


def load_metrics(out_dir="outputs/metrics"):
    """Load every saved metrics file into a dictionary {name: metrics}."""
    results = {}
    if os.path.isdir(out_dir):
        for file in sorted(os.listdir(out_dir)):
            if file.endswith(".json"):
                with open(os.path.join(out_dir, file)) as f:
                    results[file[:-5]] = json.load(f)
    return results
