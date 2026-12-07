"""저장한 일정 테스트. 자료는 tests/fakes.py 의 관광지 · 양조장."""

from uuid import UUID

from auth import AuthenticatedUser, get_current_user
from services import trips

USER_ID = "22222222-2222-4222-8222-222222222222"
OTHER_ID = "33333333-3333-4333-8333-333333333333"


def _login(client, user_id=USER_ID):
    client.app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(id=UUID(user_id))


def _trip(title="부모님과 제주", items=None):
    items = items or [
        {"time": "오전", "kind": "spot", "spot_id": 1, "title": "지어낸 이름", "reason": "바다"},
        {"time": "오후", "kind": "brewery", "brewery_id": "a", "title": "가", "reason": "술"},
    ]
    return {"title": title, "itinerary": [{"day": 1, "date": "2026-12-08", "weather": "맑음", "items": items}]}


def test_trips_require_login(client):
    assert client.get("/me/trips").status_code == 401
    assert client.post("/me/trips", json=_trip()).status_code == 401
    assert client.delete("/me/trips/1").status_code == 401


def test_save_list_delete(client, repo):
    _login(client)
    saved = client.post("/me/trips", json=_trip("  부모님과   제주 "))
    assert saved.status_code == 201
    body = saved.json()
    assert body["title"] == "부모님과 제주"
    items = body["itinerary"][0]["items"]
    # 이름은 화면이 보낸 값이 아니라 DB 의 이름으로 바뀝니다.
    assert items[0]["title"] == repo.get_spot(1)["title"]
    assert items[1]["title"] == "가 양조장"
    assert body["itinerary"][0]["date"] == "2026-12-08"

    client.post("/me/trips", json=_trip("두 번째"))
    assert [t["title"] for t in client.get("/me/trips").json()] == ["두 번째", "부모님과 제주"]  # 최근 것 먼저
    assert client.delete(f"/me/trips/{body['id']}").status_code == 204
    assert [t["title"] for t in client.get("/me/trips").json()] == ["두 번째"]
    assert client.delete(f"/me/trips/{body['id']}").status_code == 404


def test_places_not_in_db_are_dropped(client):
    _login(client)
    mixed = [
        {"time": "오전", "kind": "spot", "spot_id": 9999, "title": "가짜 장소", "reason": "?"},
        {"time": "점심", "kind": "brewery", "brewery_id": "zzz", "title": "가짜 양조장", "reason": "?"},
        {"time": "오후", "kind": "spot", "spot_id": 3, "title": "x", "reason": "진짜"},
    ]
    items = client.post("/me/trips", json=_trip(items=mixed)).json()["itinerary"][0]["items"]
    assert [i["spot_id"] for i in items] == [3]

    only_fake = [{"time": "오전", "kind": "spot", "spot_id": 9999, "title": "가짜", "reason": "?"}]
    assert client.post("/me/trips", json=_trip(items=only_fake)).status_code == 422


def test_invalid_input_is_422(client):
    _login(client)
    assert client.post("/me/trips", json=_trip(title="   ")).status_code == 422
    assert client.post("/me/trips", json=_trip(title="가" * 41)).status_code == 422
    four_days = _trip()
    four_days["itinerary"] = four_days["itinerary"] * 4
    assert client.post("/me/trips", json=four_days).status_code == 422
    assert client.post("/me/trips", json={"title": "빈 일정", "itinerary": []}).status_code == 422


def test_each_user_sees_and_deletes_only_own(client):
    _login(client)
    trip_id = client.post("/me/trips", json=_trip()).json()["id"]
    _login(client, OTHER_ID)
    assert client.get("/me/trips").json() == []
    assert client.delete(f"/me/trips/{trip_id}").status_code == 404
    _login(client)
    assert len(client.get("/me/trips").json()) == 1


def test_at_most_50_trips(client, monkeypatch):
    _login(client)
    monkeypatch.setattr(trips, "MAX_TRIPS_PER_USER", 2)
    assert client.post("/me/trips", json=_trip()).status_code == 201
    assert client.post("/me/trips", json=_trip()).status_code == 201
    assert client.post("/me/trips", json=_trip()).status_code == 409
