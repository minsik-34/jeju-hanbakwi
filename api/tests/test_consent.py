from uuid import UUID

from auth import AuthenticatedUser, get_current_user
from config import settings
from constants import CONSENT_VERSION

USER_ID = "22222222-2222-4222-8222-222222222222"
OTHER_ID = "33333333-3333-4333-8333-333333333333"
AGREE = {"version": CONSENT_VERSION, "agree_privacy": True, "over_14": True}
CHAT = {"messages": [{"role": "user", "content": "오메기술은 어떤 술이야?"}]}


def _login(client, user_id=USER_ID):
    client.app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(id=UUID(user_id))


def test_consent_requires_login(client):
    assert client.get("/me/consent").status_code == 401
    assert client.post("/me/consent", json=AGREE).status_code == 401


def test_new_user_has_not_agreed(client):
    _login(client)
    response = client.get("/me/consent")
    assert response.status_code == 200
    assert response.json() == {"version": CONSENT_VERSION, "agreed": False, "agreed_at": None}


def test_agree_then_status_is_agreed(client, repo):
    _login(client)
    response = client.post("/me/consent", json=AGREE)
    assert response.status_code == 200
    assert response.json()["agreed"] is True
    assert repo.consents[USER_ID]["version"] == CONSENT_VERSION
    assert client.get("/me/consent").json()["agreed"] is True


def test_consent_is_per_user(client):
    # 다른 사람의 동의가 내 동의로 보이면 안 됩니다. (user_id 는 토큰에서만)
    _login(client)
    client.post("/me/consent", json=AGREE)
    _login(client, OTHER_ID)
    assert client.get("/me/consent").json()["agreed"] is False


def test_required_items_must_be_true(client, repo):
    _login(client)
    for body in (
        {**AGREE, "agree_privacy": False},
        {**AGREE, "over_14": False},
        {"version": CONSENT_VERSION},
    ):
        assert client.post("/me/consent", json=body).status_code == 422
    assert repo.consents == {}


def test_old_version_is_rejected_and_not_counted(client, repo):
    _login(client)
    assert client.post("/me/consent", json={**AGREE, "version": "2000-01-01"}).status_code == 409
    assert repo.consents == {}
    # DB 에 옛 버전 동의만 있으면 다시 동의해야 합니다.
    repo.consents[USER_ID] = {"version": "2000-01-01", "agreed_at": "2000-01-01T00:00:00+00:00"}
    assert client.get("/me/consent").json()["agreed"] is False


def test_withdraw(client, repo):
    _login(client)
    client.post("/me/consent", json=AGREE)
    assert client.delete("/me/consent").status_code == 204
    assert USER_ID not in repo.consents
    assert client.get("/me/consent").json()["agreed"] is False


def test_chat_is_blocked_before_consent_without_counting(client, repo, monkeypatch):
    _login(client)
    monkeypatch.setattr(settings, "gemini_api_key", "server-key")
    response = client.post("/agent/chat", json=CHAT)
    assert response.status_code == 403
    assert repo.chat_request_count == 0
    assert repo.chat_free_used == 0


def test_chat_works_after_consent(client, monkeypatch):
    from routers import agent
    from schemas import ChatResponse

    _login(client)
    monkeypatch.setattr(settings, "gemini_api_key", "server-key")
    monkeypatch.setattr(agent, "reply_to_chat", lambda body, repo, api_key: ChatResponse(answer="답"))
    client.post("/me/consent", json=AGREE)
    assert client.post("/agent/chat", json=CHAT).status_code == 200
