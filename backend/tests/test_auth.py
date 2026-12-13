import jwt
import pytest

USER = {"name": "Amina", "email": "amina@example.com", "password": "motdepasse123"}


def login(client, email=USER["email"], password=USER["password"]):
    return client.post("/auth/login", json={"email": email, "password": password})


def auth_header(client):
    client.post("/auth/register", json=USER)
    return {"Authorization": f"Bearer {login(client).json()['access_token']}"}


def test_register_returns_user_without_password(client):
    response = client.post("/auth/register", json=USER)

    assert response.status_code == 201
    body = response.json()
    assert body["email"] == USER["email"]
    assert body["currency"] == "MAD"
    assert body["monthly_budget"] is None
    assert "password" not in body and "password_hash" not in body


def test_register_rejects_duplicate_email_ignoring_case(client):
    client.post("/auth/register", json=USER)

    response = client.post("/auth/register", json={**USER, "email": "AMINA@example.com"})

    assert response.status_code == 409


@pytest.mark.parametrize(
    "override",
    [{"password": "court"}, {"password": "é" * 37}, {"email": "pas-un-email"}, {"name": "  "}],
)
def test_register_validates_input(client, override):
    assert client.post("/auth/register", json={**USER, **override}).status_code == 422


def test_login_returns_token(client):
    client.post("/auth/register", json=USER)

    response = login(client, email="Amina@Example.com")

    assert response.status_code == 200
    assert response.json()["token_type"] == "bearer"


@pytest.mark.parametrize(
    "credentials",
    [{"password": "mauvais-mot-de-passe"}, {"email": "inconnu@example.com"}, {"password": "x" * 100}],
)
def test_login_rejects_bad_credentials(client, credentials):
    client.post("/auth/register", json=USER)

    assert login(client, **credentials).status_code == 401


def test_demo_account_exists_on_empty_database(client):
    assert login(client, "demo@spendsnap.dev", "demo1234").status_code == 200


def test_me_requires_a_valid_token(client):
    forged = jwt.encode({"sub": "1", "exp": 4102444800}, "x" * 40, "HS256")

    assert client.get("/auth/me").status_code == 401
    assert client.get("/auth/me", headers={"Authorization": "Bearer abc"}).status_code == 401
    assert client.get("/auth/me", headers={"Authorization": f"Bearer {forged}"}).status_code == 401


def test_me_returns_current_user(client):
    response = client.get("/auth/me", headers=auth_header(client))

    assert response.status_code == 200
    assert response.json()["name"] == USER["name"]


def test_patch_me_updates_name_and_budget(client):
    headers = auth_header(client)

    response = client.patch(
        "/auth/me", json={"name": "Amina B.", "monthly_budget": 4500.5}, headers=headers
    )

    assert response.status_code == 200
    me = client.get("/auth/me", headers=headers).json()
    assert (me["name"], me["monthly_budget"]) == ("Amina B.", 4500.5)


@pytest.mark.parametrize("payload", [{"name": None}, {"monthly_budget": -1}])
def test_patch_me_rejects_invalid_values(client, payload):
    assert client.patch("/auth/me", json=payload, headers=auth_header(client)).status_code == 422
