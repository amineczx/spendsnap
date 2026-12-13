import datetime as dt
from collections import defaultdict
from decimal import Decimal

from fastapi import APIRouter, Depends, Query
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Expense, User
from app.schemas import MonthlyStats
from app.security import get_current_user

router = APIRouter(prefix="/stats", tags=["stats"])
TREND_MONTHS = 6
TOP_MERCHANTS = 5


def shift_month(first_day: dt.date, months: int) -> dt.date:
    year, month = divmod(first_day.year * 12 + first_day.month - 1 + months, 12)
    return dt.date(year, month + 1, 1)


def _grouped(expenses: list[Expense], key: str) -> list[tuple[str, Decimal, int]]:
    """(value of `key`, total, count), largest total first."""
    totals: dict[str, Decimal] = defaultdict(Decimal)
    counts: dict[str, int] = defaultdict(int)
    for expense in expenses:
        totals[getattr(expense, key)] += expense.amount
        counts[getattr(expense, key)] += 1
    return sorted(
        ((name, total, counts[name]) for name, total in totals.items()),
        key=lambda row: (-row[1], row[0]),
    )


@router.get("/monthly", response_model=MonthlyStats)
def monthly(
    month: str | None = Query(None, pattern=r"^20\d{2}-(0[1-9]|1[0-2])$", examples=["2026-12"]),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    first = dt.date.fromisoformat(f"{month}-01") if month else dt.date.today().replace(day=1)
    months = [shift_month(first, offset) for offset in range(1 - TREND_MONTHS, 1)]
    expenses = db.scalars(
        select(Expense).where(
            Expense.user_id == user.id,
            # Amounts in another currency cannot be added up with these.
            Expense.currency == user.currency,
            Expense.date >= months[0],
            Expense.date < shift_month(first, 1),
        )
    ).all()
    current = [e for e in expenses if e.date >= first]
    total = sum((e.amount for e in current), Decimal("0"))
    budget = user.monthly_budget
    return {
        "month": f"{first:%Y-%m}",
        "currency": user.currency,
        "total": total,
        "count": len(current),
        "budget": budget,
        "remaining": None if budget is None else budget - total,
        "by_category": [
            {"category": name, "total": amount, "count": count}
            for name, amount, count in _grouped(current, "category")
        ],
        "trend": [
            {
                "month": f"{start:%Y-%m}",
                "total": sum(
                    (e.amount for e in expenses if e.date.replace(day=1) == start), Decimal("0")
                ),
            }
            for start in months
        ],
        "top_merchants": [
            {"merchant": name, "total": amount, "count": count}
            for name, amount, count in _grouped(current, "merchant")[:TOP_MERCHANTS]
        ],
    }
