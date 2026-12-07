"""운영 확인용 주소 /status. 배포한 뒤 "무엇이 연결됐고 무엇이 빠졌는지"를 한눈에 봅니다."""

from config import settings


def test_status_reports_what_is_connected(client, monkeypatch, repo):
    monkeypatch.setattr(settings, "gemini_api_key", "test-key")
    monkeypatch.setattr(repo, "list_spots", lambda **kwargs: ([], 68))
    body = client.get("/status").json()
    assert body["database"] == "ok"
    assert body["spots"] == 68
    assert body["ai"] == "ai"
    assert body["login"] == "off"  # 테스트에서는 Supabase 주소가 비어 있음
    assert body["photos"] == 55


def test_status_without_ai_key_says_rule(client):
    assert client.get("/status").json()["ai"] == "rule"


def test_status_never_shows_secret_values(client, monkeypatch):
    monkeypatch.setattr(settings, "gemini_api_key", "super-secret-key")
    monkeypatch.setattr(settings, "supabase_service_role_key", "another-secret")
    text = client.get("/status").text
    assert "super-secret-key" not in text and "another-secret" not in text


def test_status_survives_a_broken_database(client):
    import main
    from repo import get_repo

    class BrokenRepo:
        def list_spots(self, **kwargs):
            raise RuntimeError("connection refused")

    main.app.dependency_overrides[get_repo] = lambda: BrokenRepo()
    response = client.get("/status")
    assert response.status_code == 200  # 고장 났을 때 보려고 만든 주소라, 스스로는 죽지 않아야 합니다
    assert response.json()["database"] == "error"
    assert response.json()["spots"] is None


def test_api_docs_are_hidden_on_vercel_by_default(monkeypatch):
    # 운영(Vercel)에서는 주소 문서를 숨기고, 로컬에서는 보이며, SHOW_API_DOCS 로 바꿀 수 있습니다.
    import importlib

    import config

    try:
        monkeypatch.setenv("VERCEL", "1")
        monkeypatch.delenv("SHOW_API_DOCS", raising=False)
        assert importlib.reload(config).settings.show_api_docs is False
        monkeypatch.setenv("SHOW_API_DOCS", "1")
        assert importlib.reload(config).settings.show_api_docs is True
        monkeypatch.delenv("VERCEL")
        monkeypatch.delenv("SHOW_API_DOCS")
        assert importlib.reload(config).settings.show_api_docs is True
    finally:
        monkeypatch.undo()
        importlib.reload(config)
