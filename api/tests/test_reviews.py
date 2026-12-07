"""관광지 후기 테스트. 관광지는 tests/fakes.py 의 12곳(1번 성산일출봉)."""

from uuid import UUID

from auth import AuthenticatedUser, get_current_user
from config import settings

USER_A = "11111111-1111-4111-8111-1111111111a1"
USER_B = "22222222-2222-4222-8222-2222222222b2"


def _login(client, user_id=USER_A, email="a@example.com"):
    client.app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(id=UUID(user_id), email=email, verified_google=True)


def _write(client, spot=1, rating=5, body="좋았어요"):
    return client.put(f"/me/reviews/{spot}", json={"rating": rating, "body": body})


def test_writing_requires_login(client):
    assert client.put("/me/reviews/1", json={"rating": 5, "body": "x"}).status_code == 401
    assert client.get("/me/reviews/1").status_code == 401
    assert client.delete("/me/reviews/1").status_code == 401


def test_list_is_public_and_empty_at_first(client):
    body = client.get("/spots/1/reviews").json()
    assert body == {"items": [], "total": 0, "average": None, "next_cursor": None}


def test_write_then_edit_keeps_one_review_per_person(client):
    _login(client)
    assert _write(client, rating=5, body="처음 글").status_code == 201
    second = _write(client, rating=3, body="고친 글")
    assert second.status_code == 200
    body = client.get("/spots/1/reviews").json()
    assert body["total"] == 1
    assert (body["items"][0]["rating"], body["items"][0]["body"]) == (3, "고친 글")
    assert body["average"] == 3.0


def test_public_review_hides_email_and_user_id(client):
    _login(client, email="secret@example.com")
    _write(client)
    item = client.get("/spots/1/reviews").json()["items"][0]
    assert set(item) == {"id", "author", "rating", "body", "created_at"}
    assert item["author"].startswith("제주 여행자 ")
    assert USER_A not in str(item) and "secret" not in str(item)
    _write(client, body="또")
    assert client.get("/spots/1/reviews").json()["items"][0]["author"] == item["author"]  # 늘 같은 이름


def test_average_and_newest_first(client):
    _login(client, USER_A)
    _write(client, rating=5, body="첫째")
    _login(client, USER_B)
    _write(client, rating=4, body="둘째")
    body = client.get("/spots/1/reviews").json()
    assert [i["body"] for i in body["items"]] == ["둘째", "첫째"]
    assert body["average"] == 4.5
    assert client.get("/spots/2/reviews").json()["total"] == 0  # 다른 관광지와 섞이지 않음


def test_input_rules(client):
    _login(client)
    assert _write(client, rating=0).status_code == 422
    assert _write(client, rating=6).status_code == 422
    assert _write(client, body="   ").status_code == 422
    assert _write(client, body="가" * 201).status_code == 422
    assert _write(client, body="가" * 200).status_code == 201
    assert client.put("/me/reviews/1", json={"rating": "별"}).status_code == 422


def test_unknown_spot_is_404(client, repo):
    _login(client)
    assert _write(client, spot=999).status_code == 404
    assert client.get("/spots/999/reviews").status_code == 404
    repo.spots[0]["hidden"] = True  # 숨긴 관광지에도 쓸 수 없음
    assert _write(client, spot=1).status_code == 404


def test_my_review_get_and_delete(client):
    _login(client)
    assert client.get("/me/reviews/1").status_code == 404
    _write(client)
    assert client.get("/me/reviews/1").json()["body"] == "좋았어요"
    assert client.delete("/me/reviews/1").status_code == 204
    assert client.delete("/me/reviews/1").status_code == 204  # 없어도 204
    assert client.get("/me/reviews/1").status_code == 404
    assert client.get("/spots/1/reviews").json()["total"] == 0


def test_cannot_touch_other_peoples_reviews(client):
    _login(client, USER_A)
    _write(client, body="A 의 글")
    _login(client, USER_B)
    assert client.get("/me/reviews/1").status_code == 404
    client.delete("/me/reviews/1")  # B 의 것만 지워짐 → A 의 글은 그대로
    assert [i["body"] for i in client.get("/spots/1/reviews").json()["items"]] == ["A 의 글"]


def test_cursor_walk_has_no_duplicates(client, repo):
    for n in range(5):
        repo.save_review(f"00000000-0000-4000-8000-00000000000{n}", 1, 5, f"글 {n}")
    seen, cursor = [], None
    while True:
        params = {"limit": 2, **({"cursor": cursor} if cursor else {})}
        page = client.get("/spots/1/reviews", params=params).json()
        seen += [i["id"] for i in page["items"]]
        assert page["total"] == 5
        cursor = page["next_cursor"]
        if not cursor:
            break
    assert seen == sorted(seen, reverse=True) and len(set(seen)) == 5


def test_bad_cursor_and_limit_are_422(client):
    assert client.get("/spots/1/reviews", params={"cursor": "###"}).status_code == 422
    assert client.get("/spots/1/reviews", params={"limit": 0}).status_code == 422
    assert client.get("/spots/1/reviews", params={"limit": 51}).status_code == 422


def test_admin_hides_and_restores(client, monkeypatch):
    _login(client, USER_A)
    review_id = _write(client).json()["id"]
    _login(client, USER_B, "boss@example.com")
    monkeypatch.setattr(settings, "admin_emails", {"boss@example.com"})
    assert client.put(f"/admin/reviews/{review_id}/hidden", json={"hidden": True}).json()["hidden"] is True
    assert client.get("/spots/1/reviews").json() == {"items": [], "total": 0, "average": None, "next_cursor": None}
    # 숨겨진 글은 글쓴이 본인에게는 hidden 으로 보이고, 고쳐도 숨김이 유지됨
    _login(client, USER_A)
    assert client.get("/me/reviews/1").json()["hidden"] is True
    assert _write(client, body="고침").json()["hidden"] is True
    assert client.get("/spots/1/reviews").json()["total"] == 0
    _login(client, USER_B, "boss@example.com")
    client.put(f"/admin/reviews/{review_id}/hidden", json={"hidden": False})
    assert client.get("/spots/1/reviews").json()["total"] == 1
    assert client.put("/admin/reviews/999/hidden", json={"hidden": True}).status_code == 404


def test_admin_hide_is_admin_only(client, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", {"boss@example.com"})
    assert client.put("/admin/reviews/1/hidden", json={"hidden": True}).status_code == 401
    _login(client, USER_A, "someone@example.com")
    assert client.put("/admin/reviews/1/hidden", json={"hidden": True}).status_code == 403


def test_before_010_list_is_empty_and_writes_are_503(client, repo, monkeypatch):
    repo.reviews_ready = False
    assert client.get("/spots/1/reviews").json()["items"] == []
    _login(client)
    assert _write(client).status_code == 503
    assert client.delete("/me/reviews/1").status_code == 503
    monkeypatch.setattr(settings, "admin_emails", {"a@example.com"})
    assert client.put("/admin/reviews/1/hidden", json={"hidden": True}).status_code == 503


def test_admin_review_list_search_hidden_and_cursor(client, repo, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", {"boss@example.com"})
    _login(client, USER_A, "someone@example.com")
    assert client.get("/admin/reviews").status_code == 403
    for n in range(5):
        repo.save_review(f"00000000-0000-4000-8000-00000000000{n}", 1 if n < 4 else 2, 5, f"글 {n}")
    repo.set_review_hidden(2, True)
    _login(client, USER_B, "boss@example.com")

    body = client.get("/admin/reviews").json()
    assert body["total"] == 5  # 숨긴 것도 보임
    assert [i["id"] for i in body["items"]] == [5, 4, 3, 2, 1]  # 최신 먼저
    item = body["items"][-1]
    assert set(item) >= {"id", "spot_id", "spot_title", "user_id", "author", "rating", "body", "hidden", "created_at"}
    assert item["spot_title"] == "성산일출봉" and item["author"].startswith("제주 여행자 ")

    assert [i["id"] for i in client.get("/admin/reviews", params={"hidden": "true"}).json()["items"]] == [2]
    assert [i["id"] for i in client.get("/admin/reviews", params={"q": "만장굴"}).json()["items"]] == [5]
    assert [i["id"] for i in client.get("/admin/reviews", params={"q": "글 3"}).json()["items"]] == [4]

    seen, cursor = [], None
    while True:
        page = client.get("/admin/reviews", params={"limit": 2, **({"cursor": cursor} if cursor else {})}).json()
        seen += [i["id"] for i in page["items"]]
        cursor = page["next_cursor"]
        if not cursor:
            break
    assert seen == [5, 4, 3, 2, 1]
    assert client.get("/admin/reviews", params={"cursor": "###"}).status_code == 422


def test_admin_review_list_is_empty_before_010(client, repo, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", {"boss@example.com"})
    repo.reviews_ready = False
    _login(client, USER_B, "boss@example.com")
    assert client.get("/admin/reviews").json() == {"items": [], "total": 0, "next_cursor": None}
