"""OpenCV clean-up of a receipt photo before it is given to Tesseract."""

import cv2
import numpy as np
from PIL import Image, ImageOps

TARGET_WIDTH = 1100
MAX_SIDE = 3000
MAX_SKEW_DEGREES = 8


def to_grayscale(image: Image.Image) -> np.ndarray:
    image = ImageOps.exif_transpose(image)  # phone photos are often stored sideways
    if image.mode in ("RGBA", "LA", "P"):
        image = image.convert("RGBA")
        white = Image.new("RGBA", image.size, "white")
        image = Image.alpha_composite(white, image)
    return np.asarray(image.convert("L"))


def resize(gray: np.ndarray) -> np.ndarray:
    """Enlarge small pictures and shrink huge ones."""
    height, width = gray.shape
    scale = TARGET_WIDTH / width if width < TARGET_WIDTH else 1.0
    scale = min(scale, MAX_SIDE / max(height, width))
    if scale == 1.0:
        return gray
    method = cv2.INTER_CUBIC if scale > 1 else cv2.INTER_AREA
    return cv2.resize(gray, None, fx=scale, fy=scale, interpolation=method)


def _rotate(gray: np.ndarray, angle: float, border: int) -> np.ndarray:
    height, width = gray.shape
    matrix = cv2.getRotationMatrix2D((width / 2, height / 2), angle, 1.0)
    return cv2.warpAffine(gray, matrix, (width, height), flags=cv2.INTER_CUBIC, borderValue=border)


def skew_angle(binary: np.ndarray) -> float:
    """Angle that makes the text lines sharpest in the horizontal projection."""
    scale = min(1.0, 600 / binary.shape[1])
    small = cv2.resize(binary, None, fx=scale, fy=scale, interpolation=cv2.INTER_AREA)
    ink = 255 - small

    def sharpness(angle: float) -> float:
        rows = _rotate(ink, angle, 0).sum(axis=1, dtype=np.float64)
        return float(np.square(np.diff(rows)).sum())

    coarse = max(np.arange(-MAX_SKEW_DEGREES, MAX_SKEW_DEGREES + 0.5, 0.5), key=sharpness)
    return float(max(np.arange(coarse - 0.4, coarse + 0.45, 0.1), key=sharpness))


def binarize(gray: np.ndarray) -> np.ndarray:
    return cv2.adaptiveThreshold(
        gray, 255, cv2.ADAPTIVE_THRESH_GAUSSIAN_C, cv2.THRESH_BINARY, 41, 15
    )


def crop_to_paper(gray: np.ndarray) -> np.ndarray:
    """Cut away a dark background around the ticket, when there is one."""
    _, mask = cv2.threshold(gray, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8))
    contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    if not contours:
        return gray
    paper = max(contours, key=cv2.contourArea)
    share = cv2.contourArea(paper) / gray.size
    if not 0.25 <= share <= 0.97:
        return gray
    # Everything outside the sheet becomes white so that it cannot be read as ink.
    inside = np.zeros_like(gray)
    cv2.drawContours(inside, [paper], -1, 255, cv2.FILLED)
    inside = cv2.erode(inside, np.ones((7, 7), np.uint8))
    x, y, width, height = cv2.boundingRect(paper)
    return np.where(inside > 0, gray, 255).astype(np.uint8)[y : y + height, x : x + width]


def preprocess(image: Image.Image) -> np.ndarray:
    gray = resize(crop_to_paper(to_grayscale(image)))
    gray = cv2.copyMakeBorder(gray, 30, 30, 30, 30, cv2.BORDER_CONSTANT, value=255)
    angle = skew_angle(binarize(gray))
    if abs(angle) >= 0.2:
        gray = _rotate(gray, angle, 255)
    gray = cv2.medianBlur(gray, 3)
    return binarize(gray)
