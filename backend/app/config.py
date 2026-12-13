from functools import lru_cache

from pydantic import Field
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    database_url: str = "postgresql+psycopg://spendsnap:spendsnap@localhost:5435/spendsnap"
    jwt_secret: str = Field(min_length=32)
    jwt_expire_minutes: int = 60 * 24 * 7
    cors_origins: list[str] = ["http://localhost:4204"]
    demo_email: str = "demo@spendsnap.dev"
    demo_password: str = "demo1234"
    demo_name: str = "Compte Démo"
    seed_demo_data: bool = True
    upload_dir: str = "uploads"
    max_upload_bytes: int = 5 * 1024 * 1024


@lru_cache
def get_settings() -> Settings:
    return Settings()
