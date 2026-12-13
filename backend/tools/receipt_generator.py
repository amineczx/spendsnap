"""Generate realistic Moroccan shop receipts (PNG) together with their true values.

Usage: python -m tools.receipt_generator [--out samples] [--count 30] [--seed 2026]
"""

import argparse
import json
import random
from dataclasses import dataclass
from datetime import date, timedelta
from decimal import ROUND_HALF_UP, Decimal
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

VAT_RATE = Decimal("0.20")
LINE_CHARS = 36
# Fixed so that the sample set is reproducible from one day to the next.
SAMPLES_REFERENCE_DATE = date(2026, 12, 1)

_FONT_DIRS = ["/usr/share/fonts/truetype/dejavu", "C:/Windows/Fonts"]
_FONTS = {False: ["DejaVuSansMono.ttf", "consola.ttf"], True: ["DejaVuSansMono-Bold.ttf", "consolab.ttf"]}


@dataclass(frozen=True)
class Merchant:
    name: str
    category: str
    address: str
    city: str
    items: tuple[tuple[str, float, float], ...]  # label, lowest and highest price (excl. VAT)


_GROCERIES = (
    ("Lait UHT 1L", 7, 10), ("Huile de table 1L", 16, 24), ("Sucre 2kg", 12, 16),
    ("Farine 5kg", 30, 42), ("The vert 200g", 14, 22), ("Oeufs x12", 14, 20),
    ("Pates 500g", 6, 11), ("Riz 1kg", 13, 22), ("Yaourt x8", 16, 24),
    ("Tomates 1kg", 5, 12), ("Poulet 1kg", 20, 34), ("Cafe moulu 250g", 22, 38),
    ("Eau minerale 6x1.5L", 24, 32), ("Lessive 3kg", 45, 75), ("Savon x4", 12, 20),
)
_CAFE = (
    ("Cafe noir", 9, 16), ("Nouss nouss", 10, 17), ("The a la menthe", 8, 15),
    ("Jus d'orange", 14, 25), ("Msemen", 4, 8), ("Croissant", 5, 9), ("Eau 50cl", 5, 8),
)
_MEALS = (
    ("Tajine poulet", 45, 75), ("Couscous royal", 60, 95), ("Pizza margherita", 40, 70),
    ("Salade marocaine", 18, 30), ("Brochettes mixtes", 55, 85), ("Soda 33cl", 10, 16),
)
_FUEL = (("Gasoil", 150, 380), ("Sans plomb 95", 160, 420), ("Lavage auto", 25, 45))
_PHARMACY = (
    ("Doliprane 1g", 11, 16), ("Vitamine C", 20, 45), ("Sirop toux", 22, 48),
    ("Creme solaire", 70, 140), ("Pansements", 12, 25), ("Serum physio", 15, 30),
)
_TELECOM = (("Recharge mobile", 20, 100), ("Forfait internet", 99, 199), ("Carte SIM", 15, 30))
_SHOPPING = (
    ("T-shirt coton", 60, 120), ("Jean slim", 160, 290), ("Chaussettes x3", 25, 45),
    ("Baskets", 220, 420), ("Casque audio", 90, 250), ("Ampoule LED", 15, 35),
)
_LEISURE = (("Billet cinema", 40, 65), ("Popcorn", 20, 35), ("Bowling 1 partie", 35, 55))
_BAKERY = (("Pain complet", 3, 7), ("Baguette", 2, 4), ("Gateau amande", 25, 60), ("Msemen", 4, 8))
_BOOKS = (("Roman poche", 45, 90), ("Cahier 200p", 12, 22), ("Stylos x10", 18, 35))

MERCHANTS = [
    Merchant("Marjane", "Courses", "Bd Sidi Abderrahmane", "Casablanca", _GROCERIES),
    Merchant("Carrefour", "Courses", "Av. Mohammed VI", "Rabat", _GROCERIES),
    Merchant("BIM", "Courses", "Hay Riad, Rue 12", "Rabat", _GROCERIES),
    Merchant("Label'Vie", "Courses", "Rue Ibn Sina, Agdal", "Rabat", _GROCERIES),
    Merchant("Acima", "Courses", "Bd Zerktouni", "Marrakech", _GROCERIES),
    Merchant("Café Atlas", "Restaurant et Café", "Place des Nations", "Tanger", _CAFE),
    Merchant("Restaurant Dar Zitoun", "Restaurant et Café", "Rue de la Kasbah", "Fès", _MEALS),
    Merchant("Station Afriquia", "Transport et Carburant", "Route d'El Jadida", "Casablanca", _FUEL),
    Merchant("Station Shell", "Transport et Carburant", "Route de Fès", "Meknès", _FUEL),
    Merchant("Pharmacie Al Amal", "Santé", "Av. Hassan II", "Agadir", _PHARMACY),
    Merchant("Inwi", "Télécom", "Bd d'Anfa", "Casablanca", _TELECOM),
    Merchant("Maroc Telecom", "Télécom", "Av. Annakhil", "Rabat", _TELECOM),
    Merchant("Decathlon", "Shopping", "Route de Bouskoura", "Casablanca", _SHOPPING),
    Merchant("LC Waikiki", "Shopping", "Morocco Mall", "Casablanca", _SHOPPING),
    Merchant("Megarama", "Loisirs", "Corniche Ain Diab", "Casablanca", _LEISURE),
    # Unknown to the OCR merchant list: exercises the "first lines" fallback.
    Merchant("Boulangerie Nour", "Courses", "Rue Oued Zem", "Kénitra", _BAKERY),
    Merchant("Librairie Al Qalam", "Autre", "Rue de Paris", "Oujda", _BOOKS),
]


@dataclass
class Receipt:
    lines: list[tuple[str, str]]  # text, style: "title", "center", "bold" or ""
    truth: dict

    @property
    def text(self) -> str:
        return "\n".join(line for line, _ in self.lines)


def _money(value: Decimal) -> Decimal:
    return value.quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)


def _row(left: str, right: str) -> str:
    return left[: LINE_CHARS - len(right) - 1].ljust(LINE_CHARS - len(right)) + right


def build_receipt(rng: random.Random, day: date, merchant: Merchant | None = None) -> Receipt:
    merchant = merchant or rng.choice(MERCHANTS)
    currency = rng.choice(["DH", "MAD"])
    count = rng.randint(1, min(6, len(merchant.items)))
    if merchant.items is _FUEL:
        count = 1
    items = []
    for label, low, high in rng.sample(merchant.items, count):
        quantity = rng.choice([1, 1, 1, 2, 3]) if high < 40 else 1
        price = _money(Decimal(str(round(rng.uniform(low, high), 1))))
        items.append((label, quantity, price * quantity))
    subtotal = sum((amount for *_, amount in items), Decimal("0"))
    vat = _money(subtotal * VAT_RATE)
    total = subtotal + vat

    date_format = rng.choice(["%d/%m/%Y", "%d/%m/%Y", "%d-%m-%y", "%d.%m.%Y", "%d-%m-%Y"])
    time = f"{rng.randint(8, 21):02d}:{rng.randint(0, 59):02d}"
    separator = ("-" * LINE_CHARS, "")

    lines = [
        (merchant.name.upper(), "title"),
        (merchant.address, "center"),
        (f"{merchant.city} - Tel 05{rng.randint(20, 39)}-{rng.randint(100000, 999999)}", "center"),
        separator,
        (_row(f"Date: {day.strftime(date_format)}", time), ""),
        (f"Ticket N° {rng.randint(1000, 99999)}  Caisse {rng.randint(1, 9)}", ""),
        separator,
    ]
    for label, quantity, amount in items:
        lines.append((_row(f"{quantity} x {label}" if quantity > 1 else label, f"{amount:.2f}"), ""))
    lines += [
        separator,
        (_row("SOUS-TOTAL", f"{subtotal:.2f}"), ""),
        (_row("TVA 20%", f"{vat:.2f}"), ""),
        (_row(rng.choice(["TOTAL", "TOTAL TTC", "NET A PAYER", "TOTAL"]), f"{total:.2f} {currency}"), "bold"),
        separator,
    ]
    if rng.random() < 0.4:
        given = Decimal((int(total) // 50 + 1) * 50)
        lines += [(_row("ESPECES", f"{given:.2f}"), ""), (_row("RENDU", f"{given - total:.2f}"), "")]
    else:
        lines.append((_row("CARTE BANCAIRE", f"{total:.2f}"), ""))
    lines.append((rng.choice(["Merci de votre visite", "A bientôt !", "Conservez votre ticket"]), "center"))

    truth = {
        "merchant": merchant.name,
        "date": day.isoformat(),
        "subtotal": float(subtotal),
        "vat": float(vat),
        "total": float(total),
        "currency": "MAD",
        "category": merchant.category,
    }
    return Receipt(lines, truth)


def _font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    for folder in _FONT_DIRS:
        for name in _FONTS[bold]:
            path = Path(folder) / name
            if path.exists():
                return ImageFont.truetype(str(path), size)
    raise RuntimeError("No monospace font found (install fonts-dejavu-core)")


def render(receipt: Receipt, rng: random.Random) -> Image.Image:
    """Draw the receipt, then degrade it a little like a phone photo would."""
    size = 22
    regular, bold, title = _font(size), _font(size, True), _font(32, True)
    margin = 28
    width = int(regular.getlength("0" * LINE_CHARS)) + 2 * margin
    height = 2 * margin + sum(46 if style == "title" else 31 for _, style in receipt.lines)

    paper = rng.randint(238, 255)
    ink = rng.randint(15, 70)
    image = Image.new("L", (width, height), paper)
    draw = ImageDraw.Draw(image)
    y = margin
    for text, style in receipt.lines:
        font = {"title": title, "bold": bold}.get(style, regular)
        x = (width - draw.textlength(text, font=font)) / 2 if style in ("title", "center") else margin
        draw.text((x, y), text, font=font, fill=ink)
        y += 46 if style == "title" else 31

    if rng.random() < 0.7:
        background = rng.choice([paper, paper, rng.randint(70, 130)])
        image = image.rotate(rng.uniform(-3.5, 3.5), Image.Resampling.BICUBIC, expand=True, fillcolor=background)
    if rng.random() < 0.4:
        image = image.filter(ImageFilter.GaussianBlur(rng.uniform(0.4, 0.9)))
    if rng.random() < 0.15:  # low resolution photo
        image = image.resize((int(image.width * 0.7), int(image.height * 0.7)), Image.Resampling.LANCZOS)
    # Sensor noise, drawn from `rng` to keep the output reproducible.
    noise = Image.frombytes("L", image.size, rng.randbytes(image.width * image.height))
    return Image.blend(image, noise, rng.uniform(0.02, 0.09))


def generate_samples(out_dir: Path, count: int = 30, seed: int = 2026) -> list[dict]:
    rng = random.Random(seed)
    out_dir.mkdir(parents=True, exist_ok=True)
    truths = []
    for index in range(count):
        day = SAMPLES_REFERENCE_DATE - timedelta(days=rng.randint(0, 180))
        # Cycle through the merchants so that each of them appears.
        receipt = build_receipt(rng, day, MERCHANTS[index % len(MERCHANTS)])
        name = f"receipt_{index + 1:02d}.png"
        render(receipt, rng).save(out_dir / name, optimize=True)
        truths.append({"file": name, **receipt.truth})
    (out_dir / "truth.json").write_text(
        json.dumps(truths, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    return truths


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=Path(__file__).parent.parent / "samples")
    parser.add_argument("--count", type=int, default=30)
    parser.add_argument("--seed", type=int, default=2026)
    args = parser.parse_args()
    truths = generate_samples(args.out, args.count, args.seed)
    print(f"{len(truths)} receipts written to {args.out}")


if __name__ == "__main__":
    main()
