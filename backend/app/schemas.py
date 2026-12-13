from datetime import datetime
from typing import Annotated

from pydantic import (
    AfterValidator,
    BaseModel,
    ConfigDict,
    EmailStr,
    Field,
    StringConstraints,
    field_validator,
)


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
