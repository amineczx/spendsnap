from sqlalchemy import select
from sqlalchemy.engine import Engine
from sqlalchemy.orm import Session

from app.config import Settings
from app.models import User
from app.security import hash_password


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
