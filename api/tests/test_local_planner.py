"""일정에 술 · 특산품(양조장 · 시장)을 넣는 작성기 테스트."""

import datetime as dt

from schemas import Brewery, Spot
from services.local_planner import nearest_brewery
from services.local_topic import current_month
from tests.fakes import make_spot


def _times(day):
    return [item["time"] for item in day["items"]]


def test_plan_without_include_has_no_brewery(client):
    body = client.post("/agent/plan", json={"message": "바다", "days": 1}).json()
    items = body["itinerary"][0]["items"]
    assert all(item["kind"] == "spot" for item in items)


def test_plan_with_brewery_adds_db_brewery_in_afternoon_of_last_day(client):
    body = client.post("/agent/plan", json={"message": "바다", "days": 2, "include": ["brewery"]}).json()
    last = body["itinerary"][-1]
    breweries = [item for item in last["items"] if item["kind"] == "brewery"]
    assert len(breweries) == 1
    assert breweries[0]["brewery_id"] in {"a", "b"}  # tests/fakes.py 의 양조장만
    assert breweries[0]["spot_id"] is None
    assert breweries[0]["time"] == "오후"
    assert "운전" in breweries[0]["reason"]
    order = ["오전", "점심", "오후", "저녁"]
    assert _times(last) == sorted(_times(last), key=order.index)
    assert "양조장" in body["answer"]


def test_plan_with_season_adds_market_with_month_products(client):
    body = client.post(
        "/agent/plan",
        json={"message": "바다", "days": 1, "start_date": "2026-12-05", "include": ["season"]},
    ).json()
    items = body["itinerary"][0]["items"]
    market = next(item for item in items if item["spot_id"] == 11)  # 동문재래시장(테마 시장)
    assert "12월" in market["reason"] and "노지 감귤" in market["reason"]
    assert "고사리" not in market["reason"]  # 4 · 5월 제철은 빠짐
    assert 11 in [spot["id"] for spot in body["sources"]]


def test_rule_plan_puts_one_local_theme_spot_at_lunch_each_day(client, monkeypatch):
    from config import settings

    monkeypatch.setattr(settings, "gemini_api_key", "")  # 규칙 작성기로
    body = client.post("/agent/plan", json={"message": "바다", "days": 3}).json()
    local_ids = {5, 11, 12}  # tests/fakes.py 에서 '술·특산품' 태그가 있는 곳
    for day in body["itinerary"]:
        spots = [item["spot_id"] for item in day["items"]]
        assert len(spots) == 3
        assert [i for i in spots if i in local_ids] == [spots[1]]  # 하루 1곳, 점심 자리
        assert day["items"][1]["time"] == "점심"
    assert body["itinerary"][0]["items"][0]["spot_id"] in {1, 3}  # 여행 요청(바다)은 그대로 먼저


def test_ai_prompt_asks_for_local_theme_spots():
    from schemas import PlanRequest
    from services.plan_common import PlanningInput
    from services.planner import _prompt

    spot = Spot.model_validate(make_spot(1, "동문재래시장", "쇼핑", "제주시", ["시장", "술·특산품"], False))
    text = _prompt(PlanningInput(request=PlanRequest(message="바다"), spots=[spot]))
    assert "술·특산품" in text and "하루에 1곳" in text


def test_plan_include_rejects_unknown_option(client):
    assert client.post("/agent/plan", json={"message": "바다", "include": ["casino"]}).status_code == 422


def test_nearest_brewery_skips_missing_location_and_picks_closest():
    breweries = [
        Brewery(id="far", name="먼 곳", area="제주시", lat=33.5, lng=126.2),
        Brewery(id="none", name="위치 없음", area="제주시"),
        Brewery(id="near", name="가까운 곳", area="서귀포시", lat=33.25, lng=126.56),
    ]
    spot = make_spot(1, "남쪽", "관광지", "서귀포시", [], False) | {"lat": 33.24, "lng": 126.55}
    assert nearest_brewery(breweries, [Spot.model_validate(spot)]).id == "near"
    assert nearest_brewery(breweries, []).id == "far"
    assert nearest_brewery([breweries[1]], []) is None


def test_current_month_uses_korea_time():
    # UTC 12월 31일 16시 = 한국 1월 1일 새벽 1시
    assert current_month(dt.datetime(2026, 12, 31, 16, tzinfo=dt.timezone.utc)) == 1
    assert current_month(dt.datetime(2026, 12, 31, 14, tzinfo=dt.timezone.utc)) == 12
