import csv
import datetime as dt
import io
from decimal import Decimal

from fastapi import APIRouter, Depends, HTTPException, Query, Response, UploadFile, status
from fastapi.responses import FileResponse
from sqlalchemy import ColumnElement, func, or_, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Expense, User
from app.schemas import Category, ExpenseCreate, ExpenseOut, ExpensePage, ExpenseUpdate
from app.security import get_current_user
from app.storage import delete_receipt, read_image, receipt_path, save_receipt

router = APIRouter(prefix="/expenses", tags=["expenses"])


def filters(
    date_from: dt.date | None = None,
    date_to: dt.date | None = None,
    category: Category | None = None,
    q: str | None = Query(None, max_length=100, description="Marchand ou note"),
    min_amount: Decimal | None = Query(None, ge=0),
    max_amount: Decimal | None = Query(None, ge=0),
    user: User = Depends(get_current_user),
) -> list[ColumnElement[bool]]:
    """SQL conditions of a listing; the owner condition is always the first one."""
    conditions = [Expense.user_id == user.id]
    if date_from:
        conditions.append(Expense.date >= date_from)
    if date_to:
        conditions.append(Expense.date <= date_to)
    if category:
        conditions.append(Expense.category == category)
    if q and q.strip():
        needle = q.strip().lower()
        conditions.append(
            or_(
                func.lower(Expense.merchant).contains(needle, autoescape=True),
                func.lower(Expense.note).contains(needle, autoescape=True),
            )
        )
    if min_amount is not None:
        conditions.append(Expense.amount >= min_amount)
    if max_amount is not None:
        conditions.append(Expense.amount <= max_amount)
    return conditions


def owned_expense(
    expense_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> Expense:
    expense = db.get(Expense, expense_id)
    # Someone else's expense looks exactly like a missing one.
    if expense is None or expense.user_id != user.id:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Dépense introuvable")
    return expense


@router.get("", response_model=ExpensePage)
def list_expenses(
    page: int = Query(1, ge=1, le=100_000),
    page_size: int = Query(20, ge=1, le=100),
    conditions: list = Depends(filters),
    db: Session = Depends(get_db),
) -> dict:
    count, amount = db.execute(
        select(func.count(), func.coalesce(func.sum(Expense.amount), 0)).where(*conditions)
    ).one()
    items = db.scalars(
        select(Expense)
        .where(*conditions)
        .order_by(Expense.date.desc(), Expense.id.desc())
        .offset((page - 1) * page_size)
        .limit(page_size)
    ).all()
    return {
        "items": items,
        "total": count,
        "total_amount": round(float(amount), 2),
        "page": page,
        "page_size": page_size,
    }


def _cell(value: object) -> str:
    """Keep spreadsheets from running text that looks like a formula."""
    text = "" if value is None else str(value)
    return f"'{text}" if text.startswith(("=", "+", "-", "@", "\t", "\r")) else text


@router.get("/export.csv")
def export_csv(conditions: list = Depends(filters), db: Session = Depends(get_db)) -> Response:
    output = io.StringIO()
    writer = csv.writer(output)
    writer.writerow(["date", "marchand", "categorie", "montant", "tva", "devise", "source", "note"])
    query = select(Expense).where(*conditions).order_by(Expense.date.desc(), Expense.id.desc())
    for e in db.scalars(query):
        writer.writerow(
            [
                e.date.isoformat(),
                _cell(e.merchant),
                e.category,
                f"{e.amount:.2f}",
                "" if e.vat is None else f"{e.vat:.2f}",
                e.currency,
                e.source,
                _cell(e.note),
            ]
        )
    return Response(
        # The byte order mark makes Excel read the accents correctly.
        output.getvalue().encode("utf-8-sig"),
        media_type="text/csv; charset=utf-8",
        headers={"Content-Disposition": 'attachment; filename="depenses.csv"'},
    )


@router.post("", response_model=ExpenseOut, status_code=status.HTTP_201_CREATED)
def create_expense(
    data: ExpenseCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> Expense:
    expense = Expense(user_id=user.id, **data.model_dump())
    db.add(expense)
    db.commit()
    return expense


@router.get("/{expense_id}", response_model=ExpenseOut)
def get_expense(expense: Expense = Depends(owned_expense)) -> Expense:
    return expense


@router.patch("/{expense_id}", response_model=ExpenseOut)
def update_expense(
    data: ExpenseUpdate,
    expense: Expense = Depends(owned_expense),
    db: Session = Depends(get_db),
) -> Expense:
    for field, value in data.model_dump(exclude_unset=True).items():
        setattr(expense, field, value)
    db.commit()
    return expense


@router.delete("/{expense_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_expense(
    expense: Expense = Depends(owned_expense), db: Session = Depends(get_db)
) -> None:
    image = expense.image_path
    db.delete(expense)
    db.commit()
    delete_receipt(image)


@router.put("/{expense_id}/receipt", response_model=ExpenseOut)
def upload_receipt(
    file: UploadFile,
    expense: Expense = Depends(owned_expense),
    db: Session = Depends(get_db),
) -> Expense:
    """Attach (or replace) the picture of the receipt."""
    data, _, extension = read_image(file)
    previous = expense.image_path
    expense.image_path = save_receipt(expense.user_id, data, extension)
    db.commit()
    delete_receipt(previous)
    return expense


@router.get("/{expense_id}/receipt")
def get_receipt(expense: Expense = Depends(owned_expense)) -> FileResponse:
    if expense.image_path is None or not receipt_path(expense.image_path).is_file():
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Aucun reçu pour cette dépense")
    return FileResponse(receipt_path(expense.image_path))
