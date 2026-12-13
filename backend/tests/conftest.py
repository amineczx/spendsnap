import os

# Must be set before the application is imported.
os.environ.setdefault("JWT_SECRET", "test-secret-that-is-at-least-32-characters")

import pytest
from fastapi.testclient import TestClient

from app.main import create_app


@pytest.fixture
def client():
    with TestClient(create_app("sqlite://")) as test_client:
        yield test_client
