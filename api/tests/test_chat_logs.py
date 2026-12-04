"""저장한 상담 기록 테스트 — 저장은 동의가 있어야, 보기 · 지우기는 본인 것만, 철회하면 모두 지움."""

from uuid import UUID

from auth import AuthenticatedUser, get_current_user
from constants import CONSENT_VERSION
from services.chat_logs import MAX_LOGS_PER_USER

USER_ID = "22222222-2222-4222-8222-222222222222"
OTHER_ID = "33333333-3333-4333-8333-333333333333"
CHAT = {
    "messages": [
        {"role": "user", "content": "오메기술은\n어떤 술이야? 도수와 어울리는 음식도 알려 줘"},
        {"role": "assistant", "content": "오메기술은 " + "차조로 빚은 맑은 술이에요. " * 40},  # 500자 넘는 답도 저장
    ]
}


def _login(client, repo, user_id=USER_ID, agreed=True):
    client.app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(id=UUID(user_id))
    if agreed:
        repo.consents[user_id] = {"version": CONSENT_VERSION, "agreed_at": "2026-12-04T01:00:00+00:00"}


def test_chat_logs_require_login(client):
    assert client.get("/me/chats").status_code == 401
    assert client.post("/me/chats", json=CHAT).status_code == 401
    assert client.get("/me/chats/1").status_code == 401
    assert client.delete("/me/chats/1").status_code == 401


def test_save_list_open_delete(client, repo):
    _login(client, repo)
    saved = client.post("/me/chats", json=CHAT)
    assert saved.status_code == 201
    body = saved.json()
    # 첫 질문 앞 30자 + "…", 줄바꿈은 빈칸
    assert body["title"] == "오메기술은 어떤 술이야? 도수와 어울리는 음식도 알려 …"
    assert len(body["title"]) == 31

    assert [log["id"] for log in client.get("/me/chats").json()] == [body["id"]]
    opened = client.get(f"/me/chats/{body['id']}").json()
    assert [m["role"] for m in opened["messages"]] == ["user", "assistant"]
    assert len(opened["messages"][1]["content"]) > 500

    assert client.delete(f"/me/chats/{body['id']}").status_code == 204
    assert client.get("/me/chats").json() == []
    assert client.delete(f"/me/chats/{body['id']}").status_code == 404


def test_save_needs_current_consent(client, repo):
    _login(client, repo, agreed=False)
    assert client.post("/me/chats", json=CHAT).status_code == 403
    # 옛 버전 동의도 안 됨 → 다시 동의해야 저장
    repo.consents[USER_ID] = {"version": "2026-12-04", "agreed_at": "2026-12-04T01:00:00+00:00"}
    assert client.post("/me/chats", json=CHAT).status_code == 403
    assert repo.chat_logs == []


def test_others_logs_are_hidden(client, repo):
    _login(client, repo)
    log_id = client.post("/me/chats", json=CHAT).json()["id"]
    _login(client, repo, OTHER_ID)
    assert client.get("/me/chats").json() == []
    assert client.get(f"/me/chats/{log_id}").status_code == 404
    assert client.delete(f"/me/chats/{log_id}").status_code == 404
    assert len(repo.chat_logs) == 1


def test_withdraw_consent_deletes_all_logs_of_that_user_only(client, repo):
    _login(client, repo, OTHER_ID)
    client.post("/me/chats", json=CHAT)
    _login(client, repo)
    client.post("/me/chats", json=CHAT)
    client.post("/me/chats", json=CHAT)
    assert client.delete("/me/consent").status_code == 204
    assert client.get("/me/chats").json() == []
    assert [r["user_id"] for r in repo.chat_logs] == [OTHER_ID]


def test_limit_and_validation(client, repo):
    _login(client, repo)
    for _ in range(MAX_LOGS_PER_USER):
        repo.add_chat_log(USER_ID, "제목", [{"role": "user", "content": "질문"}])
    assert client.post("/me/chats", json=CHAT).status_code == 409
    assert client.post("/me/chats", json={"messages": []}).status_code == 422
    assert client.post("/me/chats", json={"messages": [{"role": "user", "content": "x" * 4001}]}).status_code == 422
    assert client.post("/me/chats", json={"messages": [{"role": "system", "content": "x"}]}).status_code == 422
