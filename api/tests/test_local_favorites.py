"""술 · 특산품 찜 테스트. 자료는 tests/fakes.py 의 술 · 특산품."""

from uuid import UUID

from auth import AuthenticatedUser, get_current_user

USER_ID = "22222222-2222-4222-8222-222222222222"
OTHER_ID = "33333333-3333-4333-8333-333333333333"


def _login(client, user_id=USER_ID):
    client.app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(id=UUID(user_id))


def test_local_favorites_require_login(client):
    assert client.get("/me/local-favorites").status_code == 401
    assert client.post("/me/local-favorites", json={"type": "drink", "id": "omegi"}).status_code == 401
    assert client.delete("/me/local-favorites/drink/omegi").status_code == 401


def test_add_list_remove(client):
    _login(client)
    assert client.post("/me/local-favorites", json={"type": "drink", "id": "omegi"}).status_code == 201
    assert client.post("/me/local-favorites", json={"type": "product", "id": "tangerine"}).status_code == 201
    # 두 번 눌러도 201, 목록에는 한 번만
    assert client.post("/me/local-favorites", json={"type": "drink", "id": "omegi"}).status_code == 201

    items = client.get("/me/local-favorites").json()["items"]
    assert [(i["type"], i["id"], i["name"]) for i in items] == [
        ("product", "tangerine", "노지 감귤"),  # 최근에 찜한 것이 먼저
        ("drink", "omegi", "오메기술"),
    ]

    assert client.delete("/me/local-favorites/drink/omegi").status_code == 204
    assert [i["id"] for i in client.get("/me/local-favorites").json()["items"]] == ["tangerine"]


def test_unknown_item_is_404_and_bad_type_is_422(client):
    _login(client)
    assert client.post("/me/local-favorites", json={"type": "drink", "id": "nope"}).status_code == 404
    # 술 id 를 특산품으로 찜할 수는 없음
    assert client.post("/me/local-favorites", json={"type": "product", "id": "omegi"}).status_code == 404
    assert client.post("/me/local-favorites", json={"type": "spot", "id": "1"}).status_code == 422
    assert client.delete("/me/local-favorites/spot/1").status_code == 422


def test_favorites_are_per_user(client):
    _login(client)
    client.post("/me/local-favorites", json={"type": "drink", "id": "omegi"})
    _login(client, OTHER_ID)
    assert client.get("/me/local-favorites").json()["items"] == []
    # 남의 찜은 지울 수 없음 (내 것만 지우는 조건)
    client.delete("/me/local-favorites/drink/omegi")
    _login(client)
    assert len(client.get("/me/local-favorites").json()["items"]) == 1
