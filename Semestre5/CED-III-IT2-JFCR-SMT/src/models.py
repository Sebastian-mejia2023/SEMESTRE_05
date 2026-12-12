"""Neural network architectures: Dense, vanilla RNN and LSTM."""
import tensorflow as tf
from tensorflow.keras import layers, models

SEED = 42
MAX_TOKENS = 3000
SEQUENCE_LENGTH = 20
EMBEDDING_DIM = 32


def build_vectorizer(train_texts, max_tokens=MAX_TOKENS, sequence_length=SEQUENCE_LENGTH):
    """Create a TextVectorization layer whose vocabulary is learned from the training texts only."""
    vectorizer = layers.TextVectorization(max_tokens=max_tokens, output_sequence_length=sequence_length,
                                          standardize=None)
    vectorizer.adapt(tf.constant(list(train_texts)))
    return vectorizer


def _compile(model):
    """Compile a binary classifier with Adam and binary cross-entropy."""
    model.compile(optimizer="adam", loss="binary_crossentropy", metrics=["accuracy"])
    return model


def build_dense(vocab_size=MAX_TOKENS, embedding_dim=EMBEDDING_DIM, hidden_units=16, dropout=0.3, seed=SEED):
    """Dense network: averages the word embeddings, so word order is ignored (bag of words)."""
    tf.keras.utils.set_random_seed(seed)
    model = models.Sequential([
        layers.Input(shape=(SEQUENCE_LENGTH,)),
        layers.Embedding(vocab_size, embedding_dim, mask_zero=True),
        layers.GlobalAveragePooling1D(),
        layers.Dense(hidden_units, activation="relu"),
        layers.Dropout(dropout),
        layers.Dense(1, activation="sigmoid"),
    ], name="dense")
    return _compile(model)


def build_rnn(vocab_size=MAX_TOKENS, embedding_dim=EMBEDDING_DIM, hidden_units=32, dropout=0.3, seed=SEED):
    """Vanilla RNN: reads the comment word by word, carrying a hidden state."""
    tf.keras.utils.set_random_seed(seed)
    model = models.Sequential([
        layers.Input(shape=(SEQUENCE_LENGTH,)),
        layers.Embedding(vocab_size, embedding_dim, mask_zero=True),
        layers.SimpleRNN(hidden_units),
        layers.Dropout(dropout),
        layers.Dense(1, activation="sigmoid"),
    ], name="rnn")
    return _compile(model)


def build_lstm(vocab_size=MAX_TOKENS, embedding_dim=EMBEDDING_DIM, hidden_units=32, dropout=0.3, seed=SEED):
    """LSTM: like the RNN, with gates that decide what to keep, forget and output."""
    tf.keras.utils.set_random_seed(seed)
    model = models.Sequential([
        layers.Input(shape=(SEQUENCE_LENGTH,)),
        layers.Embedding(vocab_size, embedding_dim, mask_zero=True),
        layers.LSTM(hidden_units),
        layers.Dropout(dropout),
        layers.Dense(1, activation="sigmoid"),
    ], name="lstm")
    return _compile(model)


BUILDERS = {"dense": build_dense, "rnn": build_rnn, "lstm": build_lstm}
