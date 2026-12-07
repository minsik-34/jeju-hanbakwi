from uuid import UUID

import pytest

from auth import AuthenticatedUser, get_current_user
from config import settings
from services import admin_ai

ADMIN_ID = "22222222-2222-4222-8222-222222222222"


@pytest.fixture
def admin(client, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", {"b@example.com"})
    monkeypatch.setattr(settings, "gemini_api_key", "test-key")
    client.app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(id=UUID(ADMIN_ID), email="b@example.com", verified_google=True)
    return client


def _gemini(monkeypatch, answer):
    """Gemini 대신 정해 둔 답을 돌려주고, 받은 질문 글을 모아 둡니다."""
    asked = []

    def fake(prompt, api_key):
        asked.append((prompt, api_key))
        return answer

    monkeypatch.setattr(admin_ai, "_ask_gemini", fake)
    return asked


def test_ai_routes_need_admin(client, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", {"boss@example.com"})
    client.app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(id=UUID(ADMIN_ID), email="x@example.com")
    assert client.post("/admin/ai/plan", json={"text": "감귤 추가"}).status_code == 403
    assert client.post("/admin/ai/apply", json={"actions": []}).status_code == 403


def test_plan_does_not_change_db_and_merges_update(admin, monkeypatch, repo):
    asked = _gemini(monkeypatch, {
        "message": "한라봉을 추가하고 감귤 제철을 고쳐요.",
        "actions": [
            {"op": "create", "kind": "products", "data": {"name": "한라봉", "kind": "과일", "months": [12, 1, 2]}, "reason": "새 특산품"},
            {"op": "update", "kind": "products", "id": "tangerine", "data": {"months": [10, 11]}, "reason": "제철 수정"},
        ],
    })
    before = repo.admin_list("local_products")
    body = admin.post("/admin/ai/plan", json={"text": "한라봉 추가하고 감귤은 10~11월로"}).json()

    assert repo.admin_list("local_products") == before  # 미리보기는 DB 를 바꾸지 않음
    assert asked[0][1] == "test-key" and "한라봉 추가" in asked[0][0] and "tangerine" in asked[0][0]
    create, update = body["actions"]
    assert create["problem"] is None and create["data"]["months"] == [12, 1, 2]
    assert update["data"]["name"] == "노지 감귤" and update["data"]["months"] == [10, 11]  # 지금 값과 합친 전체 값


def test_plan_flags_bad_actions_instead_of_applying(admin, monkeypatch):
    _gemini(monkeypatch, {"message": "", "actions": [
        {"op": "create", "kind": "breweries", "data": {"name": "먼 양조장", "area": "제주시", "lat": 35.0, "lng": 129.0}},
        {"op": "create", "kind": "breweries", "data": {"name": "술 모르는 양조장", "area": "제주시", "drinks": ["없는술"]}},
        {"op": "update", "kind": "drinks", "id": "없는id", "data": {"name": "x"}},
        {"op": "delete", "kind": "drinks", "id": "omegi"},  # 지우기는 없음
        {"op": "create", "kind": "drinks", "data": {"name": "  ", "kind": "약주"}},
    ]})
    actions = admin.post("/admin/ai/plan", json={"text": "여러 가지"}).json()["actions"]
    assert "제주도 밖" in actions[0]["problem"]
    assert "없는술" in actions[1]["problem"]
    assert "없는 항목" in actions[2]["problem"]
    assert "건너뜁니다" in actions[3]["problem"]
    assert actions[4]["problem"]


def test_new_drink_can_be_used_by_new_brewery_in_same_plan(admin, monkeypatch):
    _gemini(monkeypatch, {"message": "ok", "actions": [
        {"op": "create", "kind": "drinks", "data": {"name": "한라산 막걸리", "kind": "막걸리"}},
        {"op": "create", "kind": "breweries", "data": {"name": "한라 양조장", "area": "제주시", "drinks": ["한라산 막걸리"]}},
    ]})
    actions = admin.post("/admin/ai/plan", json={"text": "막걸리와 양조장"}).json()["actions"]
    assert [a["problem"] for a in actions] == [None, None]


def test_plan_caps_actions_and_handles_garbage(admin, monkeypatch):
    many = [{"op": "hide", "kind": "drinks", "id": "omegi"}] * 15
    _gemini(monkeypatch, {"message": "많아요", "actions": many})
    assert len(admin.post("/admin/ai/plan", json={"text": "다 숨겨"}).json()["actions"]) == 10
    _gemini(monkeypatch, {"actions": "엉뚱한 글"})
    body = admin.post("/admin/ai/plan", json={"text": "?"}).json()
    assert body["actions"] == [] and body["message"]


def test_plan_errors(admin, monkeypatch):
    assert admin.post("/admin/ai/plan", json={"text": "   "}).status_code == 422
    assert admin.post("/admin/ai/plan", json={"text": "가" * 1001}).status_code == 422

    def boom(prompt, api_key):
        raise admin_ai.AdminAiError("AI 응답을 사용할 수 없어요.")

    monkeypatch.setattr(admin_ai, "_ask_gemini", boom)
    assert admin.post("/admin/ai/plan", json={"text": "감귤"}).status_code == 503
    monkeypatch.setattr(settings, "gemini_api_key", "")
    assert admin.post("/admin/ai/plan", json={"text": "감귤"}).status_code == 503


def test_apply_changes_db_and_public_sees_it(admin, repo):
    actions = [
        {"op": "create", "kind": "products", "data": {"name": "한라봉", "kind": "과일", "months": [12, 1]}},
        {"op": "update", "kind": "drinks", "id": "omegi", "data": {"taste": "새콤한 단맛"}},
        {"op": "hide", "kind": "breweries", "id": "a"},
    ]
    results = admin.post("/admin/ai/apply", json={"actions": actions}).json()["results"]
    assert [r["ok"] for r in results] == [True, True, True]
    assert "한라봉" in [p["name"] for p in admin.get("/local/products").json()["items"]]
    omegi = next(d for d in admin.get("/local/drinks").json()["items"] if d["id"] == "omegi")
    assert omegi["taste"] == "새콤한 단맛" and omegi["name"] == "오메기술"  # 안 건드린 칸은 그대로
    assert "a" not in [b["id"] for b in admin.get("/local/breweries").json()["items"]]


def test_apply_rechecks_and_ignores_sent_problem_field(admin, repo):
    # 클라이언트가 problem 을 비우고 나쁜 값을 보내도 서버가 다시 막는다. 나머지는 반영된다.
    actions = [
        {"op": "create", "kind": "breweries", "data": {"name": "먼 양조장", "area": "제주시", "lat": 35.0, "lng": 129.0}, "problem": None},
        {"op": "create", "kind": "drinks", "data": {"name": "좋은 술", "kind": "약주"}},
        {"op": "hide", "kind": "drinks", "id": "없는id"},
    ]
    before = len(repo.admin_list("local_breweries"))
    results = admin.post("/admin/ai/apply", json={"actions": actions}).json()["results"]
    assert [r["ok"] for r in results] == [False, True, False]
    assert len(repo.admin_list("local_breweries")) == before
    assert admin.post("/admin/ai/apply", json={"actions": [{"op": "hide", "kind": "drinks", "id": "omegi"}] * 11}).status_code == 422
    assert admin.post("/admin/ai/apply", json={"actions": [{"op": "delete", "kind": "drinks"}]}).status_code == 422
    assert admin.post("/admin/ai/apply", json={"actions": [{"op": "hide", "kind": "spots", "id": "1"}]}).status_code == 422
