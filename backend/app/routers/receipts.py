from fastapi import APIRouter, Depends, HTTPException, UploadFile, status

from app.models import User
from app.ocr.pipeline import scan_image
from app.schemas import ScanOut
from app.security import get_current_user
from app.storage import read_image

router = APIRouter(prefix="/receipts", tags=["receipts"])


# A plain function: FastAPI runs it in a thread, so OCR does not block the server.
@router.post("/scan", response_model=ScanOut)
def scan(file: UploadFile, user: User = Depends(get_current_user)) -> ScanOut:
    """Read a receipt and return the fields found. Nothing is saved."""
    _, image, _ = read_image(file)
    try:
        result = scan_image(image)
    except RuntimeError:  # Tesseract failed or timed out
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "Lecture du reçu impossible")
    found = result.extraction
    return ScanOut(
        merchant=found.merchant,
        date=found.date,
        amount=found.total,
        vat=found.vat,
        currency=found.currency,
        category=found.category,
        confidence=found.confidence,
        ocr_text=result.text,
    )
