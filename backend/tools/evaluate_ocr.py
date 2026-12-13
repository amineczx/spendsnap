"""Scan every sample receipt and report the accuracy of each extracted field.

Usage: python -m tools.evaluate_ocr [--samples samples] [--report ../docs/ocr-accuracy.md]
"""

import argparse
import json
import tempfile
from datetime import date
from decimal import Decimal
from pathlib import Path

from PIL import Image

from app.ocr.pipeline import scan_image
from app.ocr.text import fold
from tools.receipt_generator import generate_samples

FIELDS = {"merchant": "Marchand", "date": "Date", "total": "Total (± 0,01)", "vat": "TVA (± 0,01)"}


def matches(name: str, found, expected) -> bool:
    if found is None:
        return False
    if name == "merchant":
        return fold(found) == fold(expected)
    if name == "date":
        return found.isoformat() == expected
    return abs(found - Decimal(str(expected))) <= Decimal("0.01")


def evaluate(folder: Path) -> tuple[dict[str, int], int, list[str]]:
    truths = json.loads((folder / "truth.json").read_text(encoding="utf-8"))
    correct = dict.fromkeys(FIELDS, 0)
    errors = []
    for truth in truths:
        with Image.open(folder / truth["file"]) as image:
            result = scan_image(image, today=date.max.replace(year=9998)).extraction
        for name in FIELDS:
            found = getattr(result, name)
            if matches(name, found, truth[name]):
                correct[name] += 1
            else:
                errors.append(f"{truth['file']} {name}: lu {found!s}, attendu {truth[name]}")
    return correct, len(truths), errors


def table(rows: list[tuple[str, dict[str, int], int]]) -> str:
    lines = ["| Champ | " + " | ".join(title for title, *_ in rows) + " |"]
    lines.append("|---|" + "---|" * len(rows))
    for name, label in FIELDS.items():
        cells = [f"{c[name]}/{n} ({100 * c[name] / n:.1f} %)" for _, c, n in rows]
        lines.append(f"| {label} | " + " | ".join(cells) + " |")
    return "\n".join(lines)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--samples", type=Path, default=Path(__file__).parent.parent / "samples")
    parser.add_argument("--report", type=Path)
    parser.add_argument("--holdout", type=int, default=60, help="extra unseen receipts (0: none)")
    args = parser.parse_args()

    correct, count, errors = evaluate(args.samples)
    rows = [(f"Échantillons ({count} reçus)", correct, count)]
    if args.holdout:
        with tempfile.TemporaryDirectory() as folder:
            generate_samples(Path(folder), args.holdout, seed=7)
            holdout, total, _ = evaluate(Path(folder))
        rows.append((f"Contrôle ({total} reçus)", holdout, total))

    print(table(rows))
    for error in errors:
        print(error)
    if args.report:
        args.report.parent.mkdir(parents=True, exist_ok=True)
        detail = "\n".join(f"- {error}" for error in errors) or "Aucune."
        args.report.write_text(
            "# Précision de l'OCR\n\n"
            "Mesurée sur des reçus synthétiques générés par `tools/receipt_generator.py` "
            "(rotation, flou, bruit, basse résolution) : des photos réelles donneront "
            "de moins bons résultats. Le jeu « Contrôle » (graine différente) n'a pas "
            "servi à régler les règles.\n\n"
            f"{table(rows)}\n\n## Erreurs sur les échantillons\n\n{detail}\n\n"
            "## Reproduire\n\n```sh\n"
            "docker compose run --rm --no-deps -u root -v ./backend:/src/backend "
            "-v ./docs:/src/docs -w /src/backend api \\\n"
            "  sh -c \"python -m tools.receipt_generator && "
            "python -m tools.evaluate_ocr --report ../docs/ocr-accuracy.md\"\n```\n",
            encoding="utf-8",
        )


if __name__ == "__main__":
    main()
