import io
import json
import shutil
from pathlib import Path

import pytest
from PIL import Image

from app.config import get_settings

SAMPLES = Path(__file__).parent.parent / "samples"
TRUTH = {t["file"]: t for t in json.loads((SAMPLES / "truth.json").read_text(encoding="utf-8"))}
needs_tesseract = pytest.mark.skipif(shutil.which("tesseract") is None, reason="no tesseract")


def scan(client, headers, data, name="ticket.png"):
    return client.post("/receipts/scan", files={"file": (name, data)}, headers=headers)


@needs_tesseract
@pytest.mark.parametrize("name", ["receipt_01.png", "receipt_10.png"])
def test_scan_reads_a_sample_receipt_without_saving(client, headers, name):
    response = scan(client, headers, (SAMPLES / name).read_bytes())

    assert response.status_code == 200
    found, truth = response.json(), TRUTH[name]
    for field, key in [("merchant",) * 2, ("date",) * 2, ("amount", "total"), ("vat",) * 2]:
        assert found[field] == truth[key]
    assert found["category"] == truth["category"]
    assert "TOTAL" in found["ocr_text"] or "PAYER" in found["ocr_text"]
    assert client.get("/expenses", headers=headers).json()["total"] == 0


def test_scan_requires_authentication(client):
    assert scan(client, {}, b"x").status_code == 401


def test_scan_rejects_what_is_not_an_accepted_image(client, headers):
    gif = io.BytesIO()
    Image.new("L", (10, 10)).save(gif, "GIF")

    assert scan(client, headers, b"not an image").status_code == 415
    assert scan(client, headers, gif.getvalue()).status_code == 415
    assert scan(client, headers, (SAMPLES / "receipt_01.png").read_bytes()[:500]).status_code == 415


def test_scan_rejects_a_file_over_the_limit(client, headers):
    too_big = b"0" * (get_settings().max_upload_bytes + 1)

    assert scan(client, headers, too_big).status_code == 413
