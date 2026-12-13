import unicodedata


def fold(value: str) -> str:
    """Upper case without accents, for tolerant matching."""
    decomposed = unicodedata.normalize("NFKD", value)
    return "".join(c for c in decomposed if not unicodedata.combining(c)).upper()
