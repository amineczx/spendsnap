"""Expense categories, known Moroccan merchants and keyword rules."""

import re
from difflib import SequenceMatcher

from app.ocr.text import fold

GROCERIES = "Courses"
FOOD = "Restaurant et Café"
TRANSPORT = "Transport et Carburant"
HEALTH = "Santé"
TELECOM = "Télécom"
SHOPPING = "Shopping"
LEISURE = "Loisirs"
OTHER = "Autre"
CATEGORIES = (GROCERIES, FOOD, TRANSPORT, HEALTH, TELECOM, SHOPPING, LEISURE, OTHER)

# (canonical name or None to keep the printed line, category, aliases in folded form)
KNOWN_MERCHANTS: tuple[tuple[str | None, str, tuple[str, ...]], ...] = (
    ("Marjane", GROCERIES, ("MARJANE",)),
    ("Carrefour", GROCERIES, ("CARREFOUR",)),
    ("BIM", GROCERIES, ("BIM",)),
    ("Label'Vie", GROCERIES, ("LABEL'VIE", "LABEL VIE", "LABELVIE")),
    ("Acima", GROCERIES, ("ACIMA",)),
    ("Aswak Assalam", GROCERIES, ("ASWAK ASSALAM",)),
    ("Station Afriquia", TRANSPORT, ("AFRIQUIA",)),
    ("Station Shell", TRANSPORT, ("SHELL",)),
    ("Station TotalEnergies", TRANSPORT, ("TOTALENERGIES",)),
    ("Inwi", TELECOM, ("INWI",)),
    ("Maroc Telecom", TELECOM, ("MAROC TELECOM", "IAM")),
    ("Orange", TELECOM, ("ORANGE MAROC",)),
    ("Decathlon", SHOPPING, ("DECATHLON",)),
    ("LC Waikiki", SHOPPING, ("LC WAIKIKI",)),
    ("Megarama", LEISURE, ("MEGARAMA",)),
    # Generic trades: the printed line is the merchant name.
    (None, HEALTH, ("PHARMACIE", "PARAPHARMACIE")),
    (None, FOOD, ("CAFE", "RESTAURANT", "SNACK", "PIZZERIA")),
    (None, GROCERIES, ("BOULANGERIE", "EPICERIE", "SUPERMARCHE")),
)

# Fallback when the merchant says nothing about the category.
KEYWORDS: dict[str, tuple[str, ...]] = {
    GROCERIES: ("LAIT", "HUILE", "SUCRE", "FARINE", "OEUFS", "PAIN", "BAGUETTE", "LEGUMES"),
    FOOD: ("TAJINE", "COUSCOUS", "PIZZA", "NOUSS", "THE A LA MENTHE", "BURGER", "SANDWICH"),
    TRANSPORT: ("GASOIL", "SANS PLOMB", "CARBURANT", "PEAGE", "TAXI", "LAVAGE AUTO"),
    HEALTH: ("DOLIPRANE", "SIROP", "VITAMINE", "PANSEMENT", "MEDICAMENT"),
    TELECOM: ("RECHARGE", "FORFAIT", "CARTE SIM", "INTERNET"),
    SHOPPING: ("T-SHIRT", "JEAN", "BASKETS", "CHAUSSETTES", "CHEMISE", "ROBE"),
    LEISURE: ("CINEMA", "BOWLING", "POPCORN", "CONCERT", "PARC"),
}


def _contains(line: str, alias: str) -> bool:
    return re.search(rf"(?<![A-Z]){re.escape(alias)}(?![A-Z])", line) is not None


def _resembles(line: str, alias: str) -> bool:
    """Tolerate a wrong character or two, for long enough names only."""
    if len(alias) < 6:
        return False
    words = line.split()
    size = len(alias.split())
    return any(
        SequenceMatcher(None, " ".join(words[i : i + size]), alias).ratio() >= 0.8
        for i in range(len(words) - size + 1)
    )


def find_merchant(lines: list[str]) -> tuple[str | None, str | None, float]:
    """Return (name, category, confidence) from the first lines of a receipt."""
    head = lines[:5]
    for matches, confidence in ((_contains, 0.95), (_resembles, 0.8)):
        for line in head:
            folded = fold(line)
            for name, category, aliases in KNOWN_MERCHANTS:
                if any(matches(folded, alias) for alias in aliases):
                    return name or _clean_name(line), category, confidence
    for line in head:
        name = _clean_name(line)
        folded = fold(name)
        # Specks and ruled lines are read as runs such as "eee": ask for real letters.
        if len({c for c in folded if c.isalpha()}) >= 3 and not re.search(
            r"\b(TICKET|CAISSE|DATE|TEL|TOTAL|BIENVENUE|FACTURE|RECU)\b", folded
        ):
            return name, None, 0.5
    return None, None, 0.0


def _clean_name(line: str) -> str:
    name = re.sub(r"[^\w '&.-]", " ", line)
    name = " ".join(name.split()).strip(" .-'_")
    return (name.title() if name.isupper() else name)[:120]


def guess_category(merchant_category: str | None, text: str) -> tuple[str, float]:
    if merchant_category:
        return merchant_category, 0.9
    folded = fold(text)
    hits = {
        category: sum(_contains(folded, word) for word in words)
        for category, words in KEYWORDS.items()
    }
    best = max(hits, key=hits.get)
    if hits[best] == 0:
        return OTHER, 0.3
    return best, 0.7 if hits[best] > 1 else 0.5
