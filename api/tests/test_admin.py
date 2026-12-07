from uuid import UUID

import httpx

import auth
from auth import AuthenticatedUser, get_current_user
from config import settings

USER_ID = "44444444-4444-4444-8444-444444444444"


def _login(client, email):
    client.app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(id=UUID(USER_ID), email=email)


def test_admin_needs_login(client):
    assert client.get("/admin/me").status_code == 401


def test_non_admin_gets_403(client, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", {"boss@example.com"})
    _login(client, "someone@example.com")
    assert client.get("/admin/me").status_code == 403


def test_admin_is_allowed_ignoring_case(client, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", {"boss@example.com"})
    _login(client, "boss@example.com")
    response = client.get("/admin/me")
    assert response.status_code == 200
    assert response.json() == {"id": USER_ID, "email": "boss@example.com", "admin": True}


def test_empty_admin_list_means_nobody(client, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", set())
    _login(client, "")
    assert client.get("/admin/me").status_code == 403


def test_token_email_is_read_and_lowercased(monkeypatch):
    monkeypatch.setattr(settings, "supabase_url", "https://x.example")
    monkeypatch.setattr(settings, "supabase_service_role_key", "test")
    reply = httpx.Response(200, json={"id": USER_ID, "email": "Boss@Example.com"})
    monkeypatch.setattr(auth.httpx, "get", lambda *a, **k: reply)
    user = get_current_user("Bearer t")
    assert user.email == "boss@example.com"
