"""회원 탈퇴 테스트. 자료는 tests/fakes.py 의 가짜 DB."""

from uuid import UUID

from auth import AuthenticatedUser, get_current_user

USER_ID = "22222222-2222-4222-8222-222222222222"
OTHER_ID = "33333333-3333-4333-8333-333333333333"


def _login(client, user_id=USER_ID):
    client.app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(id=UUID(user_id))


def _trip():
    item = {"time": "오전", "kind": "spot", "spot_id": 1, "title": "x", "reason": "y"}
    return {"title": "내 일정", "itinerary": [{"day": 1, "items": [item]}]}


def test_delete_requires_login(client):
    assert client.delete("/me").status_code == 401


def test_delete_removes_only_my_data_and_account(client, repo):
    # 나와 다른 사람이 모두 찜 · 일정을 남긴 상태
    for user in (USER_ID, OTHER_ID):
        _login(client, user)
        assert client.post("/me/favorites", json={"spot_id": 1}).status_code == 201
        assert client.post("/me/trips", json=_trip()).status_code == 201

    _login(client)
    assert client.delete("/me").status_code == 204
    assert repo.deleted_users == [USER_ID]
    assert repo.deleted_auth_users == [USER_ID]
    assert client.get("/me/favorites").json() == []
    assert client.get("/me/trips").json() == []

    # 다른 사람 자료는 그대로
    _login(client, OTHER_ID)
    assert len(client.get("/me/favorites").json()) == 1
    assert len(client.get("/me/trips").json()) == 1


def test_auth_delete_failure_is_503_after_data_is_gone(client, repo):
    _login(client)
    client.post("/me/trips", json=_trip())
    repo.fail_auth_delete = True
    response = client.delete("/me")
    assert response.status_code == 503
    assert "다시 시도" in response.json()["detail"]
    # 자료는 이미 지웠으므로 다시 시도하면 계정만 지우면 됩니다.
    assert client.get("/me/trips").json() == []
