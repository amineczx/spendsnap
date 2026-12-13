from datetime import date
from decimal import Decimal

import pytest

from app.ocr.extract import extract

TODAY = date(2026, 12, 13)
TICKET = """
MARJANE
Bd Sidi Abderrahmane
Casablanca - Tel 0523-571497
Date: 01/11/2026 09:18
3 x Poulet 1kg 83.10
SOUS-TOTAL 230.60
TVA 20% 46.12
NET A PAYER 276.72 MAD
ESPECES 300.00
RENDU 23.28
"""


def test_full_ticket():
    found = extract(TICKET, TODAY)

    assert (found.merchant, found.category, found.currency) == ("Marjane", "Courses", "MAD")
    assert found.date == date(2026, 11, 1)
    assert (found.total, found.vat) == (Decimal("276.72"), Decimal("46.12"))
    assert found.confidence["total"] > 0.9 and found.confidence["date"] > 0.9


@pytest.mark.parametrize(
    "line, expected",
    [
        ("Date: 05/10/2026 14:02", date(2026, 10, 5)),
        ("05-10-26", date(2026, 10, 5)),
        ("Le 5.10.2026", date(2026, 10, 5)),
        ("2026-10-05", date(2026, 10, 5)),
        ("31/02/2026", None),  # does not exist
        ("05/10/2031", None),  # in the future
        ("Tel 0523-571497", None),
    ],
)
def test_date_formats(line, expected):
    assert extract(line, TODAY).date == expected


@pytest.mark.parametrize(
    "text, expected",
    [
        ("SOUS-TOTAL 100.00\nTOTAL TTC 120,00 DH", "120.00"),
        ("T0TAL 1 234,50 DH", "1234.50"),
        ("MONTANT 55. 90", "55.90"),
        ("TOTAL\n88.00 MAD", "88.00"),
        ("Pain 3.00\nGateau 45.00\nESPECES 200.00\nRENDU 152.00", "45.00"),  # fallback
        ("Merci de votre visite", None),
    ],
)
def test_total(text, expected):
    assert extract(text, TODAY).total == (Decimal(expected) if expected else None)


def test_vat_is_deduced_when_its_line_is_unreadable():
    found = extract("SOUS-TOTAL 50.00\nTOTAL 60.00 DH", TODAY)

    assert found.vat == Decimal("10.00")
    assert found.confidence["vat"] < 0.9


@pytest.mark.parametrize(
    "text, merchant, category",
    [
        ("STATION AFRIQUIA\nGasoil 300.00", "Station Afriquia", "Transport et Carburant"),
        ("PHARMACIE DU CENTRE\nTOTAL 30.00", "Pharmacie Du Centre", "Santé"),
        ("CARREF0UR\nTOTAL 30.00", "Carrefour", "Courses"),  # misread letter
        ("eee\nCHEZ HASSAN\nTajine 60.00\nCouscous 80.00", "Chez Hassan", "Restaurant et Café"),
        ("SOCIETE XYZ\nDivers 10.00", "Societe Xyz", "Autre"),
    ],
)
def test_merchant_and_category(text, merchant, category):
    found = extract(text, TODAY)

    assert (found.merchant, found.category) == (merchant, category)
