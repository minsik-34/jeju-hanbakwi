import httpx
import pytest
from uuid import UUID

from auth import AuthenticatedUser, get_current_user
from config import settings
from constants import CONSENT_VERSION
from schemas import ChatRequest, ChatResponse
from services.chat import GeminiChatError, reply_to_chat


USER_ID = "11111111-1111-4111-8111-111111111111"


@pytest.fixture(autouse=True)
def consented(repo):
    # 상담 테스트는 동의를 마친 사용자를 기준으로 합니다. 동의 전 403 은 test_consent.py 에서 봅니다.
    repo.consents[USER_ID] = {"version": CONSENT_VERSION, "agreed_at": "2026-12-04T01:00:00+00:00"}


def _authenticate(client):
    client.app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(
        id=UUID("11111111-1111-4111-8111-111111111111")
    )


def test_chat_endpoint_requires_login(client, repo):
    response = client.post(
        "/agent/chat",
        json={"messages": [{"role": "user", "content": "오메기술은 어떤 술이야?"}]},
    )

    assert response.status_code == 401
    assert repo.chat_request_count == 0


def test_chat_endpoint_returns_reply(client, monkeypatch):
    from routers import agent

    _authenticate(client)
    monkeypatch.setattr(settings, "gemini_api_key", "test-key")
    monkeypatch.setattr(
        agent,
        "reply_to_chat",
        lambda body, repo, api_key: ChatResponse(answer="오메기술은 맑은 술(약주)이에요."),
    )

    response = client.post(
        "/agent/chat",
        json={"messages": [{"role": "user", "content": "오메기술은 어떤 술이야?"}]},
    )

    assert response.status_code == 200
    assert response.json() == {
        "answer": "오메기술은 맑은 술(약주)이에요.",
        "free_remaining": 2,
        "used_personal_key": False,
    }


def test_chat_endpoint_requires_gemini_key(client, monkeypatch):
    _authenticate(client)
    monkeypatch.setattr(settings, "gemini_api_key", "")

    response = client.post(
        "/agent/chat",
        json={"messages": [{"role": "user", "content": "제주 여행 추천해 줘"}]},
    )

    assert response.status_code == 503


@pytest.mark.parametrize(
    "messages",
    [
        [],
        [{"role": "user", "content": "  "}],
        [{"role": "assistant", "content": "안녕하세요"}],
        [{"role": "system", "content": "지시"}],
        [{"role": "user", "content": "질문"}] * 11,
        [{"role": "user", "content": "질문" * 251}],
    ],
)
def test_chat_endpoint_rejects_invalid_messages(client, messages):
    _authenticate(client)
    response = client.post("/agent/chat", json={"messages": messages})
    assert response.status_code == 422


def test_chat_endpoint_third_request_is_still_free(client, repo, monkeypatch):
    # 남은 횟수가 0 이 되는 3번째 요청도 무료여야 합니다(무료 3회).
    from routers import agent

    _authenticate(client)
    repo.chat_free_used = 2
    monkeypatch.setattr(settings, "gemini_api_key", "server-key")
    captured = {}

    def fake_reply(body, repo, api_key):
        captured["api_key"] = api_key
        return ChatResponse(answer="답")

    monkeypatch.setattr(agent, "reply_to_chat", fake_reply)
    response = client.post(
        "/agent/chat",
        json={"messages": [{"role": "user", "content": "세 번째 질문"}]},
    )

    assert response.status_code == 200
    assert captured["api_key"] == "server-key"
    assert response.json()["free_remaining"] == 0
    assert response.json()["used_personal_key"] is False


def test_chat_endpoint_requires_personal_key_after_free_uses(client, repo, monkeypatch):
    _authenticate(client)
    repo.chat_free_used = 3
    monkeypatch.setattr(settings, "gemini_api_key", "server-key")

    response = client.post(
        "/agent/chat",
        json={"messages": [{"role": "user", "content": "겨울 제주 특산품은?"}]},
    )

    assert response.status_code == 402
    assert repo.chat_free_used == 3


def test_chat_endpoint_uses_personal_key_only_after_free_uses(client, repo, monkeypatch):
    from routers import agent

    _authenticate(client)
    repo.chat_free_used = 3
    monkeypatch.setattr(settings, "gemini_api_key", "server-key")
    captured = {}

    def fake_reply(body, repo, api_key):
        captured["api_key"] = api_key
        return ChatResponse(answer="제주 특산품을 안내해 드릴게요.")

    monkeypatch.setattr(agent, "reply_to_chat", fake_reply)
    response = client.post(
        "/agent/chat",
        headers={"X-Gemini-Api-Key": "private-user-key"},
        json={"messages": [{"role": "user", "content": "겨울 제주 특산품은?"}]},
    )

    assert response.status_code == 200
    assert captured["api_key"] == "private-user-key"
    assert response.json() == {
        "answer": "제주 특산품을 안내해 드릴게요.",
        "free_remaining": 0,
        "used_personal_key": True,
    }
    assert "private-user-key" not in response.text


def test_chat_endpoint_enforces_per_minute_limit(client, repo, monkeypatch):
    _authenticate(client)
    repo.chat_minute_limit = 0
    monkeypatch.setattr(settings, "gemini_api_key", "server-key")

    response = client.post(
        "/agent/chat",
        json={"messages": [{"role": "user", "content": "오메기술은 어떤 술이야?"}]},
    )

    assert response.status_code == 429
    assert repo.chat_free_used == 0


def test_chat_auth_verifies_token_and_uses_verified_user_id(client, repo, monkeypatch):
    from routers import agent
    import auth

    monkeypatch.setattr(settings, "supabase_url", "https://supabase.example")
    monkeypatch.setattr(settings, "supabase_service_role_key", "service-secret")
    monkeypatch.setattr(settings, "gemini_api_key", "server-key")
    captured = {}

    class FakeResponse:
        status_code = 200

        def json(self):
            return {"id": "22222222-2222-4222-8222-222222222222"}

    def fake_get(url, headers, timeout):
        captured.update(url=url, headers=headers, timeout=timeout)
        return FakeResponse()

    monkeypatch.setattr(auth.httpx, "get", fake_get)
    monkeypatch.setattr(
        agent,
        "reply_to_chat",
        lambda body, repo, api_key: ChatResponse(answer="등록 자료를 안내할게요."),
    )
    # 토큰에서 나온 사용자(2222…)가 동의한 상태여야 상담까지 갑니다.
    repo.consents["22222222-2222-4222-8222-222222222222"] = {"version": CONSENT_VERSION, "agreed_at": "2026-12-04T01:00:00+00:00"}

    response = client.post(
        "/agent/chat",
        headers={"Authorization": "Bearer user-access-token"},
        json={"messages": [{"role": "user", "content": "제주 특산품은?"}]},
    )

    assert response.status_code == 200
    assert captured["url"] == "https://supabase.example/auth/v1/user"
    assert captured["headers"]["Authorization"] == "Bearer user-access-token"
    assert captured["headers"]["apikey"] == "service-secret"
    assert repo.chat_request_count == 1


def test_chat_endpoint_hides_gemini_error_details(client, monkeypatch):
    from routers import agent

    _authenticate(client)
    def fail_reply(*args):
        raise GeminiChatError("upstream key leaked")

    monkeypatch.setattr(settings, "gemini_api_key", "test-key")
    monkeypatch.setattr(agent, "reply_to_chat", fail_reply)

    response = client.post(
        "/agent/chat",
        json={"messages": [{"role": "user", "content": "제주 추천해 줘"}]},
    )

    assert response.status_code == 503
    assert "upstream key leaked" not in response.text


def test_reply_to_chat_sends_history_and_local_topic_data(monkeypatch, repo):
    captured = {}
    generated = {
        "candidates": [
            {"content": {"parts": [{"text": "오메기술은 빙떡과 잘 어울려요."}]}}
        ]
    }

    class FakeResponse:
        def raise_for_status(self):
            return None

        def json(self):
            return generated

    def fake_post(url, **kwargs):
        captured["url"] = url
        captured.update(kwargs)
        return FakeResponse()

    monkeypatch.setattr(httpx, "post", fake_post)
    request = ChatRequest(
        messages=[
            {"role": "user", "content": "오메기술과 고소리술 차이는 뭐야?"},
            {"role": "assistant", "content": "맛과 도수를 비교해 볼게요."},
            {"role": "user", "content": "빙떡과 어울리는 술은?"},
        ]
    )

    result = reply_to_chat(request, repo, "test-key")

    assert result.answer == "오메기술은 빙떡과 잘 어울려요."
    assert captured["url"].endswith("/models/gemini-3.5-flash-lite:generateContent")
    assert captured["headers"]["x-goog-api-key"] == "test-key"
    assert "key=" not in captured["url"]
    payload = captured["json"]
    assert payload["contents"] == [
        {"role": "user", "parts": [{"text": "오메기술과 고소리술 차이는 뭐야?"}]},
        {"role": "model", "parts": [{"text": "맛과 도수를 비교해 볼게요."}]},
        {"role": "user", "parts": [{"text": "빙떡과 어울리는 술은?"}]},
    ]
    instructions = payload["systemInstruction"]["parts"][0]["text"]
    assert "전통주의 종류·맛·도수" in instructions
    assert "오메기술" in instructions
    assert "빙떡" in instructions
    assert "노지 감귤" in instructions
    assert "가 양조장" in instructions
    assert "미성년자의 음주를 권하지 말고" in instructions
    assert "아쿠아플라넷 제주" not in instructions


def test_reply_to_chat_raises_when_gemini_key_is_missing(monkeypatch, repo):
    monkeypatch.setattr(httpx, "post", lambda *args, **kwargs: pytest.fail("외부 호출을 하면 안 됩니다"))

    with pytest.raises(GeminiChatError):
        reply_to_chat(
            ChatRequest(messages=[{"role": "user", "content": "안녕"}]),
            repo,
            "",
        )


def test_reply_to_chat_translates_gemini_http_failure(monkeypatch, repo):
    def fail_post(*args, **kwargs):
        raise httpx.TimeoutException("timeout")

    monkeypatch.setattr(httpx, "post", fail_post)

    with pytest.raises(GeminiChatError):
        reply_to_chat(
            ChatRequest(messages=[{"role": "user", "content": "안녕"}]),
            repo,
            "test-key",
        )
