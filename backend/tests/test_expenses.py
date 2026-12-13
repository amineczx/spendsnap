import csv
import io
from datetime import date
from pathlib import Path

import pytest
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.config import get_settings
from app.models import Expense
from app.seed import seed_demo_expenses

SAMPLE = Path(__file__).parent.parent / "samples" / "receipt_01.png"
BASE = {"merchant": "Marjane", "amount": 100.5, "date": "2026-11-10", "category": "Courses"}


def add(client, headers, **changes):
    response = client.post("/expenses", json={**BASE, **changes}, headers=headers)
    assert response.status_code == 201, response.text
    return response.json()


def attach(client, headers, expense_id):
    files = {"file": ("ticket.png", SAMPLE.read_bytes())}
    return client.put(f"/expenses/{expense_id}/receipt", files=files, headers=headers)


def stored_files():
    return [p for p in Path(get_settings().upload_dir).rglob("*") if p.is_file()]


def test_create_read_update_delete(client, headers):
    created = add(client, headers, note="Semaine 45")
    url = f"/expenses/{created['id']}"
    assert (created["source"], created["currency"], created["has_receipt"]) == ("manual", "MAD", False)

    updated = client.patch(url, json={"amount": 80, "note": None}, headers=headers).json()
    assert (updated["amount"], updated["note"], updated["merchant"]) == (80, None, "Marjane")

    assert client.delete(url, headers=headers).status_code == 204
    assert client.get(url, headers=headers).status_code == 404


@pytest.mark.parametrize(
    "change",
    [{"amount": 0}, {"amount": 1.005}, {"category": "Voyage"}, {"merchant": " "}, {"date": "1990-01-01"}],
)
def test_invalid_values_are_rejected(client, headers, change):
    assert client.post("/expenses", json={**BASE, **change}, headers=headers).status_code == 422


def test_required_fields_cannot_be_erased(client, headers):
    url = f"/expenses/{add(client, headers)['id']}"

    assert client.patch(url, json={"merchant": None}, headers=headers).status_code == 422


def test_filters_and_pagination(client, headers):
    add(client, headers)
    add(client, headers, merchant="BIM", amount=30, date="2026-12-01")
    add(client, headers, merchant="Café Atlas", amount=20, category="Restaurant et Café", note="100% arabica")

    def found(**params):
        body = client.get("/expenses", params=params, headers=headers).json()
        return [item["merchant"] for item in body["items"]]

    assert found() == ["BIM", "Café Atlas", "Marjane"]  # newest first
    assert found(date_from="2026-12-01") == ["BIM"]
    assert found(date_to="2026-11-30", category="Courses") == ["Marjane"]
    assert found(q="atlas") == ["Café Atlas"]
    assert found(q="100%") == ["Café Atlas"]
    assert found(q="%") == ["Café Atlas"]  # a literal, not a wildcard
    assert found(min_amount=25, max_amount=50) == ["BIM"]
    assert found(page=2, page_size=2) == ["Marjane"]
    body = client.get("/expenses?page_size=1", headers=headers).json()
    assert (body["total"], body["total_amount"]) == (3, 150.5)


def test_users_only_see_their_own_expenses(client, make_user):
    owner, other = make_user(), make_user("karim@example.com")
    expense_id = add(client, owner)["id"]
    assert attach(client, owner, expense_id).status_code == 200
    url = f"/expenses/{expense_id}"

    assert client.get(url, headers=other).status_code == 404
    assert client.patch(url, json={"amount": 1}, headers=other).status_code == 404
    assert client.delete(url, headers=other).status_code == 404
    assert client.get(f"{url}/receipt", headers=other).status_code == 404
    assert attach(client, other, expense_id).status_code == 404
    assert client.get("/expenses", headers=other).json()["total"] == 0
    assert client.get("/stats/monthly?month=2026-11", headers=other).json()["total"] == 0
    assert "Marjane" not in client.get("/expenses/export.csv", headers=other).text
    assert client.get(url, headers=owner).json()["amount"] == 100.5


def test_receipt_image_is_served_replaced_and_deleted(client, headers):
    expense_id = add(client, headers)["id"]
    url = f"/expenses/{expense_id}"
    assert client.get(f"{url}/receipt", headers=headers).status_code == 404

    assert attach(client, headers, expense_id).json()["has_receipt"] is True
    attach(client, headers, expense_id)
    served = client.get(f"{url}/receipt", headers=headers)

    assert served.headers["content-type"] == "image/png"
    assert served.content == SAMPLE.read_bytes()
    assert len(stored_files()) == 1
    client.delete(url, headers=headers)
    assert stored_files() == []


def test_monthly_stats(client, headers):
    client.patch("/auth/me", json={"monthly_budget": 1000}, headers=headers)
    add(client, headers, amount=100)
    add(client, headers, amount=50)
    add(client, headers, merchant="Inwi", amount=200, category="Télécom")
    add(client, headers, amount=40, date="2026-06-30")  # first month of the trend
    add(client, headers, amount=999, date="2026-05-31")  # too old
    add(client, headers, amount=999, date="2026-12-01")  # after the month asked
    add(client, headers, amount=999, currency="EUR")

    stats = client.get("/stats/monthly?month=2026-11", headers=headers).json()

    assert (stats["total"], stats["count"], stats["remaining"]) == (350, 3, 650)
    assert [(c["category"], c["total"]) for c in stats["by_category"]] == [("Télécom", 200), ("Courses", 150)]
    assert [m["month"] for m in stats["trend"]] == [f"2026-{m:02d}" for m in range(6, 12)]
    assert [m["total"] for m in stats["trend"]] == [40, 0, 0, 0, 0, 350]
    assert stats["top_merchants"][0] == {"merchant": "Inwi", "total": 200, "count": 1}
    assert client.get("/stats/monthly?month=2026-13", headers=headers).status_code == 422


def test_csv_export_is_filtered_and_neutralises_formulas(client, headers):
    add(client, headers, merchant="=HYPERLINK(1)", note="Été")
    add(client, headers, category="Autre")

    response = client.get("/expenses/export.csv?category=Courses", headers=headers)
    rows = list(csv.DictReader(io.StringIO(response.content.decode("utf-8-sig"))))

    assert response.headers["content-type"].startswith("text/csv")
    assert [(r["marchand"], r["montant"], r["note"]) for r in rows] == [("'=HYPERLINK(1)", "100.50", "Été")]


def test_demo_seed_fills_six_months_once(client):
    settings, engine = get_settings(), client.app.state.engine
    today = date(2026, 12, 13)

    seed_demo_expenses(engine, settings, today)
    seed_demo_expenses(engine, settings, today)  # does nothing the second time

    with Session(engine) as db:
        assert db.scalar(select(func.count(Expense.id))) == 120
        assert db.scalar(select(func.count(Expense.image_path))) == 20
        first, last = db.execute(select(func.min(Expense.date), func.max(Expense.date))).one()
    assert date(2026, 7, 1) <= first and last <= today
    assert len(stored_files()) == 20
    login = {"email": settings.demo_email, "password": settings.demo_password}
    token = client.post("/auth/login", json=login).json()["access_token"]
    me = client.get("/auth/me", headers={"Authorization": f"Bearer {token}"}).json()
    assert me["monthly_budget"] == 6000
