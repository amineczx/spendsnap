import datetime as dt
from datetime import datetime
from decimal import Decimal
from typing import Annotated, Literal

from pydantic import (
    AfterValidator,
    BaseModel,
    ConfigDict,
    EmailStr,
    Field,
    StringConstraints,
    field_validator,
    model_validator,
)

from app.ocr.categories import CATEGORIES


def _fits_bcrypt(value: str) -> str:
    if len(value.encode()) > 72:
        raise ValueError("Le mot de passe est trop long (72 octets maximum)")
    return value


Name = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=100)]
Email = Annotated[EmailStr, AfterValidator(str.lower)]


class RegisterIn(BaseModel):
    name: Name
    email: Email
    password: Annotated[str, Field(min_length=8), AfterValidator(_fits_bcrypt)]


class LoginIn(BaseModel):
    email: Email
    password: str


class UserUpdate(BaseModel):
    name: Name | None = None
    monthly_budget: float | None = Field(default=None, ge=0, le=9_999_999_999)

    @field_validator("name")
    @classmethod
    def name_not_null(cls, value: str | None) -> str:
        # Omitting the name is fine; sending null is not (the column is required).
        if value is None:
            raise ValueError("Le nom ne peut pas être vide")
        return value


class UserOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    email: str
    currency: str
    monthly_budget: float | None
    created_at: datetime


class TokenOut(BaseModel):
    access_token: str
    token_type: str = "bearer"


Category = Literal[CATEGORIES]
MerchantName = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=120)]
Money = Annotated[Decimal, Field(gt=0, max_digits=10, decimal_places=2)]
Tax = Annotated[Decimal, Field(ge=0, max_digits=10, decimal_places=2)]
Currency = Annotated[str, StringConstraints(to_upper=True, pattern="^[A-Za-z]{3}$")]
Day = Annotated[dt.date, Field(ge=dt.date(2000, 1, 1), le=dt.date(2100, 12, 31))]
Note = Annotated[str, Field(max_length=500)]


class ExpenseCreate(BaseModel):
    merchant: MerchantName
    amount: Money
    date: Day
    category: Category
    currency: Currency = "MAD"
    vat: Tax | None = None
    note: Note | None = None
    source: Literal["manual", "ocr"] = "manual"
    ocr_text: Annotated[str, Field(max_length=20_000)] | None = None
    confidence: dict[str, Annotated[float, Field(ge=0, le=1)]] | None = None


class ExpenseUpdate(BaseModel):
    merchant: MerchantName | None = None
    amount: Money | None = None
    date: Day | None = None
    category: Category | None = None
    currency: Currency | None = None
    vat: Tax | None = None
    note: Note | None = None

    @model_validator(mode="after")
    def required_fields_not_null(self) -> "ExpenseUpdate":
        for name in ("merchant", "amount", "date", "category", "currency"):
            if name in self.model_fields_set and getattr(self, name) is None:
                raise ValueError(f"Le champ {name} ne peut pas être vide")
        return self


class ExpenseOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    merchant: str
    amount: float
    vat: float | None
    currency: str
    date: dt.date
    category: str
    note: str | None
    source: str
    ocr_text: str | None
    confidence: dict[str, float] | None
    has_receipt: bool
    created_at: datetime


class ExpensePage(BaseModel):
    items: list[ExpenseOut]
    total: int
    total_amount: float
    page: int
    page_size: int


class ScanOut(BaseModel):
    merchant: str | None
    date: dt.date | None
    amount: float | None
    vat: float | None
    currency: str
    category: str
    confidence: dict[str, float]
    ocr_text: str


class CategoryTotal(BaseModel):
    category: str
    total: float
    count: int


class MonthTotal(BaseModel):
    month: str
    total: float


class MerchantTotal(BaseModel):
    merchant: str
    total: float
    count: int


class MonthlyStats(BaseModel):
    month: str
    currency: str
    total: float
    count: int
    budget: float | None
    remaining: float | None
    by_category: list[CategoryTotal]
    trend: list[MonthTotal]
    top_merchants: list[MerchantTotal]
