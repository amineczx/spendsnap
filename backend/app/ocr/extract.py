"""Turn the raw OCR text of a receipt into fields, with a confidence per field."""

import re
from dataclasses import dataclass, field
import datetime as dt
from datetime import date, timedelta
from decimal import Decimal

from app.ocr.categories import find_merchant, guess_category
from app.ocr.text import fold

# "1 234.50", "1234,50", "12. 50"; never a piece of a date such as 12.10.2026
_AMOUNT = re.compile(
    r"(?<![\d.,/-])(\d{1,3}(?: \d{3})+|\d{1,7}) ?[.,] ?(\d{2})(?![\d/]|[.,-]\d)"
)
_DATE_DMY = re.compile(r"(?<!\d)(\d{1,2}) ?([/.-]) ?(\d{1,2}) ?\2 ?(\d{4}|\d{2})(?!\d)")
_DATE_YMD = re.compile(r"(?<!\d)(20\d{2})([/.-])(\d{1,2})\2(\d{1,2})(?!\d)")

# Most specific first; the weight doubles as the confidence of the match.
_TOTAL_LABELS = (
    (r"NET ?A ?PAYER", 0.95),
    (r"TOTAL ?TTC", 0.95),
    (r"MONTANT ?TTC", 0.9),
    (r"\bTOTAL\b", 0.9),
    (r"\bMONTANT\b", 0.75),
    (r"\bA ?PAYER\b", 0.75),
)
_NOT_TOTAL = re.compile(r"SOUS|\bHT\b|\bTVA\b|ARTICLE|REMISE|RENDU")
# Money that moved but is not what was bought.
_NOT_BOUGHT = re.compile(r"ESPECE|RENDU|MONNAIE|RECU|VERSE|REMIS|SOLDE")


@dataclass
class Extraction:
    merchant: str | None = None
    date: dt.date | None = None
    total: Decimal | None = None
    vat: Decimal | None = None
    currency: str = "MAD"
    category: str = "Autre"
    confidence: dict[str, float] = field(default_factory=dict)


def amounts_in(line: str) -> list[Decimal]:
    return [Decimal(f"{units.replace(' ', '')}.{cents}") for units, cents in _AMOUNT.findall(line)]


def _label_form(line: str) -> str:
    """Fold a line and repair the digit/letter confusions inside words (T0TAL)."""
    folded = fold(line)
    folded = re.sub(r"(?<=[A-Z])0|0(?=[A-Z])", "O", folded)
    return re.sub(r"(?<=[A-Z])[1|](?=[A-Z])", "I", folded)


def find_date(lines: list[str], today: date) -> tuple[date | None, float]:
    candidates: list[tuple[float, date]] = []
    for line in lines:
        found = [(int(y), int(m), int(d), 4) for y, _, m, d in _DATE_YMD.findall(line)]
        found += [(int(y), int(m), int(d), len(y)) for d, _, m, y in _DATE_DMY.findall(line)]
        for year, month, day, year_digits in found:
            try:
                value = date(year + 2000 if year_digits == 2 else year, month, day)
            except ValueError:
                continue
            if not date(2000, 1, 1) <= value <= today + timedelta(days=1):
                continue
            score = 0.95 if "DATE" in _label_form(line) else 0.85 if year_digits == 4 else 0.75
            candidates.append((score, value))
    if not candidates:
        return None, 0.0
    score, value = max(candidates, key=lambda candidate: candidate[0])
    return value, score


def _labelled_amount(lines: list[str], labels: list[str], pattern: str) -> Decimal | None:
    for line, label in zip(lines, labels):
        if re.search(pattern, label) and (values := amounts_in(line)):
            return values[-1]
    return None


def find_total_and_vat(lines: list[str]) -> tuple[Decimal | None, float, Decimal | None, float]:
    labels = [_label_form(line) for line in lines]

    total, total_score = None, 0.0
    for pattern, score in _TOTAL_LABELS:
        for index, label in enumerate(labels):
            if not re.search(pattern, label) or _NOT_TOTAL.search(label):
                continue
            values = amounts_in(lines[index])
            # The amount is sometimes printed on the line under its label.
            if not values and index + 1 < len(lines) and not re.search("[A-Z]{4}", labels[index + 1]):
                values = amounts_in(lines[index + 1])
            if values:
                total, total_score = values[-1], score
                break
        if total is not None:
            break

    subtotal = _labelled_amount(lines, labels, r"SOUS.?TOTAL|TOTAL ?HT\b|MONTANT ?HT\b")
    vat = None
    vat_score = 0.0
    for line, label in zip(lines, labels):
        # "TOTAL TVA 20% 4.00" is the tax, "TOTAL TTC (TVA incluse)" is not.
        if re.search(r"\bT\.?V\.?A\b", label) and "TTC" not in label and (values := amounts_in(line)):
            vat, vat_score = values[-1], 0.9
            break

    # Cross-check: subtotal + VAT must give the total.
    if subtotal is not None and vat is not None:
        expected = subtotal + vat
        if total == expected:
            total_score, vat_score = 0.99, 0.97
        elif total is None:
            total, total_score = expected, 0.7
    if vat is None and subtotal is not None and total is not None and 0 < total - subtotal < subtotal:
        vat, vat_score = total - subtotal, 0.6
    if vat is not None and total is not None and vat >= total:
        vat, vat_score = None, 0.0

    if total is None:
        values = [
            value
            for line, label in zip(lines, labels)
            if not _NOT_BOUGHT.search(label)
            for value in amounts_in(line)
        ]
        if values:
            total, total_score = max(values), 0.4
    return total, total_score, vat, vat_score


def find_currency(text: str) -> tuple[str, float]:
    folded = fold(text)
    if re.search(r"(?<![A-Z])(MAD|DHS?|DIRHAMS?)(?![A-Z])", folded):
        return "MAD", 0.95
    if "€" in text or re.search(r"\bEUR\b", folded):
        return "EUR", 0.9
    return "MAD", 0.5


def extract(text: str, today: date | None = None) -> Extraction:
    lines = [line.strip() for line in text.splitlines() if line.strip()]
    merchant, merchant_category, merchant_score = find_merchant(lines)
    day, date_score = find_date(lines, today or date.today())
    total, total_score, vat, vat_score = find_total_and_vat(lines)
    currency, currency_score = find_currency(text)
    category, category_score = guess_category(merchant_category, text)
    return Extraction(
        merchant=merchant,
        date=day,
        total=total,
        vat=vat,
        currency=currency,
        category=category,
        confidence={
            "merchant": merchant_score,
            "date": date_score,
            "total": total_score,
            "vat": vat_score,
            "currency": currency_score,
            "category": category_score,
        },
    )
