import os

# Must be set before the application is imported.
os.environ.setdefault("JWT_SECRET", "test-secret-that-is-at-least-32-characters")
os.environ["SEED_DEMO_DATA"] = "false"

import pytest
from fastapi.testclient import TestClient

from app.config import get_settings
from app.main import create_app


@pytest.fixture
def client(tmp_path, monkeypatch):
    monkeypatch.setattr(get_settings(), "upload_dir", str(tmp_path / "uploads"))
    with TestClient(create_app("sqlite://")) as test_client:
        yield test_client


@pytest.fixture
def make_user(client):
    """Register an account and return its authorization header."""

    def make(email="amina@example.com"):
        account = {"name": "Test", "email": email, "password": "motdepasse123"}
        client.post("/auth/register", json=account)
        token = client.post("/auth/login", json=account).json()["access_token"]
        return {"Authorization": f"Bearer {token}"}

    return make


@pytest.fixture
def headers(make_user):
    return make_user()
