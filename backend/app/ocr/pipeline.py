"""Image in, structured receipt out."""

from dataclasses import dataclass
from datetime import date

import pytesseract
from PIL import Image

from app.ocr.extract import Extraction, extract
from app.ocr.preprocess import preprocess

LANGUAGES = "fra+eng"
# LSTM engine, one column of text of variable sizes.
TESSERACT_CONFIG = "--oem 1 --psm 4"
TIMEOUT_SECONDS = 60


@dataclass
class ScanResult:
    extraction: Extraction
    text: str


def read_text(image: Image.Image) -> tuple[str, float]:
    """OCR an image; returns the text line by line and Tesseract's mean confidence (0-1)."""
    data = pytesseract.image_to_data(
        preprocess(image),
        lang=LANGUAGES,
        config=TESSERACT_CONFIG,
        output_type=pytesseract.Output.DICT,
        timeout=TIMEOUT_SECONDS,
    )
    lines: dict[tuple, list[str]] = {}
    scores = []
    for index, word in enumerate(data["text"]):
        score = float(data["conf"][index])
        if score < 0 or not word.strip():
            continue
        key = (data["block_num"][index], data["par_num"][index], data["line_num"][index])
        lines.setdefault(key, []).append(word)
        scores.append(score)
    text = "\n".join(" ".join(words) for words in lines.values())
    return text, sum(scores) / len(scores) / 100 if scores else 0.0


def scan_image(image: Image.Image, today: date | None = None) -> ScanResult:
    text, quality = read_text(image)
    extraction = extract(text, today)
    # A rule that matched badly read text deserves less trust.
    extraction.confidence = {
        name: round(score * (0.5 + 0.5 * quality), 2)
        for name, score in extraction.confidence.items()
    }
    return ScanResult(extraction, text)
