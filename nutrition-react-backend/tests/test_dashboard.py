from datetime import date, timedelta

import pytest

from database.models import Meal

MEAL = {"food_name": "Oatmeal", "calories": 350, "protein_g": 12.0, "carbs_g": 60.0, "fat_g": 7.0}
WORKOUT = {"type": "cardio", "duration_minutes": 45, "intensity": "moderate"}


def make_user(client, n):
    """Register + log in user n; return its auth headers."""
    email = f"u{n}@example.com"
    client.post("/api/auth/register", json={"email": email, "username": f"u{n}", "password": "secret123", "name": f"User {n}"})
    token = client.post("/api/auth/login", json={"email": email, "password": "secret123"}).json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


def test_tracking_requires_auth(client):
    assert client.get("/api/dashboard").status_code == 401
    assert client.post("/api/meals", json=MEAL).status_code == 401
    assert client.post("/api/workouts", json=WORKOUT).status_code == 401


def test_dashboard_empty_user(client):
    h = make_user(client, 1)
    data = client.get("/api/dashboard", headers=h).json()
    assert data["name"] == "User 1"
    assert data["targets"] == {"calories": 2000, "protein_g": 150.0}
    assert data["totals"] == {"calories": 0, "protein_g": 0.0, "carbs_g": 0.0, "fat_g": 0.0}
    assert data["recent"] == []


def test_dashboard_totals_and_recent(client):
    h = make_user(client, 1)
    r = client.post("/api/meals", json=MEAL, headers=h)
    assert r.status_code == 200 and r.json()["food_name"] == "Oatmeal"
    assert client.post("/api/workouts", json=WORKOUT, headers=h).status_code == 200
    data = client.get("/api/dashboard", headers=h).json()
    assert data["totals"] == {"calories": 350, "protein_g": 12.0, "carbs_g": 60.0, "fat_g": 7.0}
    assert [(i["kind"], i["title"], i["detail"]) for i in data["recent"]] == [
        ("workout", "Cardio", "45 mins • moderate"),
        ("meal", "Oatmeal", "350 kcal"),
    ]


def test_dashboard_isolated_per_user(client):
    a, b = make_user(client, 1), make_user(client, 2)
    client.post("/api/meals", json=MEAL, headers=a)
    data = client.get("/api/dashboard", headers=b).json()
    assert data["totals"]["calories"] == 0 and data["recent"] == []


def test_dashboard_excludes_other_days(client, db_session):
    h = make_user(client, 1)
    uid = client.get("/api/auth/me", headers=h).json()["id"]
    db_session.add(Meal(user_id=uid, food_name="Old", calories=999, protein_g=1, carbs_g=1, fat_g=1,
                        date=date.today() - timedelta(days=1)))
    db_session.commit()
    data = client.get("/api/dashboard", headers=h).json()
    assert data["totals"]["calories"] == 0 and data["recent"] == []


def test_dashboard_recent_capped_at_five_newest_first(client):
    h = make_user(client, 1)
    for n in range(6):
        client.post("/api/meals", json={**MEAL, "food_name": f"Meal {n}"}, headers=h)
    data = client.get("/api/dashboard", headers=h).json()
    assert data["totals"]["calories"] == 6 * 350
    assert [i["title"] for i in data["recent"]] == [f"Meal {n}" for n in (5, 4, 3, 2, 1)]


@pytest.mark.parametrize("field,value", [
    ("calories", -1), ("calories", 10**20), ("protein_g", -1.0), ("food_name", ""),
])
def test_meal_rejects_bad_values(client, field, value):
    h = make_user(client, 1)
    assert client.post("/api/meals", json={**MEAL, field: value}, headers=h).status_code == 422
    assert client.get("/api/dashboard", headers=h).json()["recent"] == []


@pytest.mark.parametrize("field,value", [
    ("duration_minutes", 0), ("duration_minutes", -5), ("duration_minutes", 10**20), ("type", ""), ("intensity", ""),
])
def test_workout_rejects_bad_values(client, field, value):
    h = make_user(client, 1)
    assert client.post("/api/workouts", json={**WORKOUT, field: value}, headers=h).status_code == 422
    assert client.get("/api/dashboard", headers=h).json()["recent"] == []


def test_meal_infinity_rejected_and_dashboard_survives(client):
    h = make_user(client, 1)
    body = '{"food_name":"x","calories":1,"protein_g":Infinity,"carbs_g":0,"fat_g":0}'
    r = client.post("/api/meals", content=body, headers={**h, "Content-Type": "application/json"})
    assert r.status_code == 422
    assert client.get("/api/dashboard", headers=h).status_code == 200
