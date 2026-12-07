import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from database.models import Base
from database.db import get_db
from main import app

engine = create_engine(
    "sqlite://",
    connect_args={"check_same_thread": False},
    poolclass=StaticPool,
)
TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)


def override_get_db():
    db = TestingSessionLocal()
    try:
        yield db
    finally:
        db.close()


@pytest.fixture(scope="function")
def setup_db():
    Base.metadata.create_all(bind=engine)
    app.dependency_overrides[get_db] = override_get_db
    yield
    app.dependency_overrides.pop(get_db, None)
    Base.metadata.drop_all(bind=engine)


@pytest.fixture
def client(setup_db):
    return TestClient(app)


USER = {
    "email": "test@example.com",
    "username": "testuser",
    "password": "secret123",
    "name": "Test User",
}


@pytest.fixture
def auth_token(client):
    client.post("/api/auth/register", json=USER)
    response = client.post(
        "/api/auth/login",
        json={"email": USER["email"], "password": USER["password"]},
    )
    return response.json()["access_token"]


def test_register(setup_db, client):
    response = client.post("/api/auth/register", json=USER)
    assert response.status_code == 200
    data = response.json()
    assert data["email"] == USER["email"]
    assert data["name"] == USER["name"]
    assert "password" not in data and "password_hash" not in data


def test_login(setup_db, client):
    client.post("/api/auth/register", json=USER)
    response = client.post(
        "/api/auth/login",
        json={"email": USER["email"], "password": USER["password"]},
    )
    assert response.status_code == 200
    assert "access_token" in response.json()

    bad = client.post(
        "/api/auth/login",
        json={"email": USER["email"], "password": "wrong"},
    )
    assert bad.status_code == 401


def test_get_me(setup_db, client, auth_token):
    response = client.get(
        "/api/auth/me", headers={"Authorization": f"Bearer {auth_token}"}
    )
    assert response.status_code == 200
    assert response.json()["email"] == USER["email"]

    assert client.get("/api/auth/me").status_code == 401
