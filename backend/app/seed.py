import datetime as dt
import io
import random
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.engine import Engine
from sqlalchemy.orm import Session

from app.config import Settings
from app.models import Expense, User
from app.ocr import categories as cat
from app.ocr.extract import extract
from app.routers.stats import shift_month
from app.security import hash_password
from app.storage import save_receipt
from tools.receipt_generator import MERCHANTS, build_receipt, render

DEMO_BUDGET = Decimal("6000")
DEMO_EXPENSES = 120
DEMO_RECEIPTS = 20
# Category -> (share of the purchases, lowest amount, highest amount) in MAD
PROFILE = {
    cat.GROCERIES: (30, 45, 520),
    cat.FOOD: (25, 15, 180),
    cat.TRANSPORT: (12, 150, 450),
    cat.HEALTH: (7, 30, 260),
    cat.TELECOM: (5, 30, 200),
    cat.SHOPPING: (8, 90, 550),
    cat.LEISURE: (8, 40, 220),
    cat.OTHER: (5, 20, 160),
}
NOTES = ("Courses de la semaine", "Déjeuner", "Avec des amis", "Cadeau", "Remboursable")


def seed_demo_user(engine: Engine, settings: Settings) -> None:
    """Create the demo account, only when the database has no user yet."""
    with Session(engine) as db:
        if db.scalar(select(User.id).limit(1)) is not None:
            return
        db.add(
            User(
                name=settings.demo_name,
                email=settings.demo_email.lower(),
                password_hash=hash_password(settings.demo_password),
            )
        )
        db.commit()


def _demo_days(today: dt.date, rng: random.Random) -> list[dt.date]:
    """Purchase dates spread evenly over the current month and the five before it."""
    start = shift_month(today.replace(day=1), -5)
    span = (today - start).days
    return sorted(
        start + dt.timedelta(days=int((index + rng.random()) * (span + 1) / DEMO_EXPENSES))
        for index in range(DEMO_EXPENSES)
    )


def seed_demo_expenses(engine: Engine, settings: Settings, today: dt.date | None = None) -> None:
    """Give the demo account six months of expenses, only when there is no expense at all."""
    with Session(engine) as db:
        if db.scalar(select(Expense.id).limit(1)) is not None:
            return
        user = db.scalar(select(User).where(User.email == settings.demo_email.lower()))
        if user is None:
            return
        if user.monthly_budget is None:
            user.monthly_budget = DEMO_BUDGET

        rng = random.Random(2026)
        days = _demo_days(today or dt.date.today(), rng)
        with_receipt = set(rng.sample(range(len(days)), DEMO_RECEIPTS))
        names = list(PROFILE)
        weights = [share for share, *_ in PROFILE.values()]
        for index, day in enumerate(days):
            category = rng.choices(names, weights)[0]
            merchant = rng.choice([m for m in MERCHANTS if m.category == category])
            expense = Expense(user_id=user.id, merchant=merchant.name, date=day, category=category)
            if index in with_receipt:
                receipt = build_receipt(rng, day, merchant)
                buffer = io.BytesIO()
                render(receipt, rng).save(buffer, "PNG", optimize=True)
                expense.amount = Decimal(str(receipt.truth["total"]))
                expense.vat = Decimal(str(receipt.truth["vat"]))
                expense.source = "ocr"
                # The text printed on the ticket stands in for a scan: no OCR at startup.
                expense.ocr_text = receipt.text
                expense.confidence = extract(receipt.text, today=day).confidence
                expense.image_path = save_receipt(user.id, buffer.getvalue(), "png")
            else:
                _, low, high = PROFILE[category]
                # Skewed towards the small amounts, like real spending.
                amount = rng.triangular(low, high, low + (high - low) * 0.25)
                expense.amount = Decimal(str(round(amount * 2) / 2))
                expense.note = rng.choice(NOTES) if rng.random() < 0.12 else None
            db.add(expense)
        db.commit()
