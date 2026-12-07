import json

import httpx

from config import settings
from schemas import PlanRequest, Spot
from services.plan_common import PlanningInput
from services.planner import GeminiPlanner


def test_agent_plan_uses_database_spots_and_returns_requested_days(client, monkeypatch):
    monkeypatch.setattr(settings, "gemini_api_key", "")
    response = client.post(
        "/agent/plan",
        json={
            "message": "부모님과 바다 여행",
            "days": 2,
            "companions": "부모님",
            "start_date": "2026-12-03",
        },
    )

    assert response.status_code == 200
    body = response.json()
    assert body["mode"] == "rule"
    assert [day["day"] for day in body["itinerary"]] == [1, 2]
    assert [day["date"] for day in body["itinerary"]] == ["2026-12-03", "2026-12-04"]
    source_ids = {spot["id"] for spot in body["sources"]}
    assert source_ids
    assert all(item["spot_id"] in source_ids for day in body["itinerary"] for item in day["items"])


def test_agent_plan_rejects_blank_message_and_invalid_days(client):
    assert client.post("/agent/plan", json={"message": "  "}).status_code == 422
    assert client.post("/agent/plan", json={"message": "제주", "days": 4}).status_code == 422


def test_gemini_planner_discards_spot_ids_not_in_database(monkeypatch):
    spot = Spot(
        id=1,
        title="성산일출봉",
        category="관광지",
        area="동부",
        address="",
        lat=33.4,
        lng=126.9,
        image_url=None,
        overview="",
        one_liner="바다 풍경",
        theme_tags=["바다"],
        indoor=False,
    )
    request = PlanningInput(
        request=PlanRequest(message="바다 여행", days=1),
        spots=[spot],
    )
    generated = {
        "answer": "바다를 따라 둘러보는 일정입니다.",
        "itinerary": [
            {
                "day": 1,
                "items": [
                    {"spot_id": 1, "time": "오전", "reason": "해안 풍경을 봅니다."},
                    {"spot_id": 999, "time": "오후", "reason": "없는 장소"},
                ],
            }
        ],
    }

    class FakeResponse:
        def raise_for_status(self):
            return None

        def json(self):
            return {"candidates": [{"content": {"parts": [{"text": json.dumps(generated)}]}}]}

    monkeypatch.setattr(httpx, "post", lambda *args, **kwargs: FakeResponse())
    result = GeminiPlanner("test-key").plan(request)

    assert result is not None
    assert result.mode == "ai"
    assert [source.id for source in result.sources] == [1]
    assert [item.spot_id for item in result.itinerary[0].items] == [1]


def test_gemini_planner_uses_shared_model_and_header_key(monkeypatch):
    """옛 모델(gemini-2.5-flash)이 막혀 일정이 늘 규칙 추천으로 빠졌던 문제를 막습니다."""
    from constants import GEMINI_ENDPOINT

    captured = {}

    def fake_post(url, **kwargs):
        captured["url"] = url
        captured.update(kwargs)
        raise httpx.ConnectError("off")

    monkeypatch.setattr(httpx, "post", fake_post)
    request = PlanningInput(request=PlanRequest(message="바다", days=1), spots=[])
    assert GeminiPlanner("test-key").plan(request) is None
    assert captured["url"] == GEMINI_ENDPOINT
    assert "gemini-2.5-flash:" not in captured["url"]
    assert captured["headers"] == {"x-goog-api-key": "test-key"}
    assert "params" not in captured


def test_agent_plan_with_spot_ids_uses_only_those_spots(client, monkeypatch):
    monkeypatch.setattr(settings, "gemini_api_key", "")
    response = client.post("/agent/plan", json={"message": "찜한 곳 위주로", "days": 2, "spot_ids": [1, 3, 4]})

    assert response.status_code == 200
    body = response.json()
    assert {spot["id"] for spot in body["sources"]} <= {1, 3, 4}
    items = [item for day in body["itinerary"] for item in day["items"]]
    assert items and {item["spot_id"] for item in items} <= {1, 3, 4}


def test_agent_plan_with_unknown_spot_ids_is_404_and_too_many_is_422(client, monkeypatch):
    monkeypatch.setattr(settings, "gemini_api_key", "")
    assert client.post("/agent/plan", json={"message": "제주", "spot_ids": [9999]}).status_code == 404
    assert client.post("/agent/plan", json={"message": "제주", "spot_ids": list(range(1, 32))}).status_code == 422


def test_agent_plan_is_limited_per_ip(client, monkeypatch):
    # 1분에 5번까지 받고 6번째는 429. 다른 IP 는 따로 셉니다.
    ip_a = {"x-forwarded-for": "203.0.113.1"}
    for _ in range(5):
        assert client.post("/agent/plan", json={"message": "제주"}, headers=ip_a).status_code == 200
    blocked = client.post("/agent/plan", json={"message": "제주"}, headers=ip_a)
    assert blocked.status_code == 429
    assert "너무 많아요" in blocked.json()["detail"]
    assert client.post("/agent/plan", json={"message": "제주"}, headers={"x-forwarded-for": "203.0.113.2"}).status_code == 200


def test_sliding_window_limiter_forgets_old_requests():
    from services.rate_limit import SlidingWindowLimiter, client_ip

    now = [0.0]
    limiter = SlidingWindowLimiter(2, 60, clock=lambda: now[0])
    assert limiter.allow("a") and limiter.allow("a")
    assert not limiter.allow("a")
    now[0] = 60.0
    assert limiter.allow("a")
    assert client_ip({"x-forwarded-for": "198.51.100.7, 10.0.0.1"}, "127.0.0.1") == "198.51.100.7"
    assert client_ip({}, "127.0.0.1") == "127.0.0.1"
    assert client_ip({}, None) == "unknown"
