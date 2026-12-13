import pytesseract
from fastapi import APIRouter, Depends, Response
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.database import get_db

router = APIRouter(tags=["health"])
REQUIRED_LANGUAGES = {"fra", "eng"}


def check_tesseract() -> dict:
    try:
        version = str(pytesseract.get_tesseract_version())
        languages = sorted(pytesseract.get_languages(config=""))
    except Exception as error:  # binary missing or broken
        return {"ok": False, "error": type(error).__name__}
    return {
        "ok": REQUIRED_LANGUAGES.issubset(languages),
        "version": version,
        "languages": languages,
    }


@router.get("/health")
def health(response: Response, db: Session = Depends(get_db)) -> dict:
    try:
        db.execute(text("SELECT 1"))
        database = {"ok": True}
    except Exception as error:
        database = {"ok": False, "error": type(error).__name__}
    tesseract = check_tesseract()
    healthy = database["ok"] and tesseract["ok"]
    if not healthy:
        response.status_code = 503
    return {"status": "ok" if healthy else "error", "database": database, "tesseract": tesseract}
