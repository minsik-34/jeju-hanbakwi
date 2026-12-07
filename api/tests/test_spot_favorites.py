"""관광지 찜 테스트. 자료는 tests/fakes.py 의 관광지."""

from uuid import UUID

from auth import AuthenticatedUser, get_current_user

USER_ID = "22222222-2222-4222-8222-222222222222"
OTHER_ID = "33333333-3333-4333-8333-333333333333"


def _login(client, user_id=USER_ID):
    client.app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(id=UUID(user_id))


def test_favorites_require_login(client):
    assert client.get("/me/favorites").status_code == 401
    assert client.post("/me/favorites", json={"spot_id": 1}).status_code == 401
    assert client.delete("/me/favorites/1").status_code == 401


def test_add_list_remove(client):
    _login(client)
    assert client.post("/me/favorites", json={"spot_id": 1}).status_code == 201
    assert client.post("/me/favorites", json={"spot_id": 3}).status_code == 201
    assert client.post("/me/favorites", json={"spot_id": 1}).status_code == 201  # 두 번 눌러도 201

    assert [s["id"] for s in client.get("/me/favorites").json()] == [3, 1]  # 최근에 찜한 것이 먼저
    assert client.delete("/me/favorites/3").status_code == 204
    assert [s["id"] for s in client.get("/me/favorites").json()] == [1]


def test_unknown_spot_is_404(client):
    _login(client)
    assert client.post("/me/favorites", json={"spot_id": 9999}).status_code == 404
    assert client.post("/me/favorites", json={"spot_id": "x"}).status_code == 422


def test_each_user_sees_only_own(client):
    _login(client)
    client.post("/me/favorites", json={"spot_id": 1})
    _login(client, OTHER_ID)
    assert client.get("/me/favorites").json() == []
    client.delete("/me/favorites/1")  # 남의 찜은 지워지지 않음
    _login(client)
    assert [s["id"] for s in client.get("/me/favorites").json()] == [1]


def test_hidden_spot_drops_from_list(client):
    _login(client)
    client.post("/me/favorites", json={"spot_id": 1})
    client.app.dependency_overrides  # 로그인 유지
    repo = client.app.dependency_overrides[__import__("repo").get_repo]()
    repo.spots[0]["hidden"] = True
    assert client.get("/me/favorites").json() == []
