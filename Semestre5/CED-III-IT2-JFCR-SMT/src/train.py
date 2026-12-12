"""Training routine for the Keras models."""
import time

import numpy as np
import tensorflow as tf
from sklearn.model_selection import train_test_split

SEED = 42


def make_validation_split(X, y, val_size=0.1, seed=SEED):
    """Split the training data into train and validation sets, stratified by label."""
    return train_test_split(X, y, test_size=val_size, random_state=seed, stratify=y)


def train_model(model, X_train, y_train, X_val, y_val, epochs=30, batch_size=32, patience=3):
    """Train with early stopping on validation loss; return the history and the training time in seconds."""
    early_stopping = tf.keras.callbacks.EarlyStopping(monitor="val_loss", patience=patience,
                                                      restore_best_weights=True)
    start = time.time()
    history = model.fit(X_train, y_train, validation_data=(X_val, y_val), epochs=epochs,
                        batch_size=batch_size, callbacks=[early_stopping], verbose=0)
    return history, time.time() - start


def predict_labels(model, X, threshold=0.5):
    """Convert predicted probabilities into 0/1 labels."""
    return (model.predict(X, verbose=0).ravel() >= threshold).astype(int)
