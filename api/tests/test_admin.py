from uuid import UUID

import httpx

import auth
from auth import AuthenticatedUser, get_current_user
from config import settings
from tests.fakes import FakeRepo

USER_ID = "44444444-4444-4444-8444-444444444444"


def _login(client, email):
    client.app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(id=UUID(USER_ID), email=email, verified_google=True)


def test_admin_needs_login(client):
    assert client.get("/admin/me").status_code == 401


def test_non_admin_gets_403(client, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", {"boss@example.com"})
    _login(client, "someone@example.com")
    assert client.get("/admin/me").status_code == 403


def test_admin_is_allowed_ignoring_case(client, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", {"boss@example.com"})
    _login(client, "boss@example.com")
    response = client.get("/admin/me")
    assert response.status_code == 200
    assert response.json() == {"id": USER_ID, "email": "boss@example.com", "admin": True}


def test_empty_admin_list_means_nobody(client, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", set())
    _login(client, "")
    assert client.get("/admin/me").status_code == 403


def test_token_email_is_read_and_lowercased(monkeypatch):
    monkeypatch.setattr(settings, "supabase_url", "https://x.example")
    monkeypatch.setattr(settings, "supabase_service_role_key", "test")
    reply = httpx.Response(200, json={"id": USER_ID, "email": "Boss@Example.com"})
    monkeypatch.setattr(auth.httpx, "get", lambda *a, **k: reply)
    user = get_current_user("Bearer t", FakeRepo())
    assert user.email == "boss@example.com"


# ---------- 관리자 CRUD · 검색 · 커서 · 숨기기 · 정지 ----------
ADMIN_ID = "22222222-2222-4222-8222-222222222222"  # fakes 의 사용자 b
OTHER = "11111111-1111-4111-8111-111111111111"  # fakes 의 사용자 a


def _admin(client, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", {"b@example.com"})
    client.app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(id=UUID(ADMIN_ID), email="b@example.com", verified_google=True)


def test_every_admin_route_is_403_for_non_admin(client, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", {"boss@example.com"})
    _login(client, "someone@example.com")
    assert client.get("/admin/breweries").status_code == 403
    assert client.post("/admin/drinks", json={"name": "x", "kind": "y"}).status_code == 403
    assert client.put("/admin/spots/1/hidden", json={"hidden": True}).status_code == 403
    assert client.put(f"/admin/users/{OTHER}/suspension", json={"suspended": True}).status_code == 403


def test_list_search_and_cursor_walk(client, monkeypatch, repo):
    _admin(client, monkeypatch)
    for i in range(5):  # 양조장 7곳으로 늘려 한 쪽 3곳씩 걷기
        repo.tables["local_breweries"].append({"id": f"z{i}", "name": f"새 양조장 {i}", "area": "제주시", "sort_order": 10 + i, "drinks": []})
    seen, cursor = [], None
    while True:
        url = "/admin/breweries?limit=3" + (f"&cursor={cursor}" if cursor else "")
        body = client.get(url).json()
        assert body["total"] == 7
        seen += [item["id"] for item in body["items"]]
        cursor = body["next_cursor"]
        if not cursor:
            break
    assert seen == ["a", "b", "z0", "z1", "z2", "z3", "z4"]  # 겹침 · 빠짐 없음
    assert [i["id"] for i in client.get("/admin/breweries?q=남원").json()["items"]] == ["b"]
    assert client.get("/admin/breweries?cursor=%%%").status_code == 422
    assert client.get("/admin/breweries?limit=51").status_code == 422


def test_create_brewery_then_public_sees_it(client, monkeypatch):
    _admin(client, monkeypatch)
    body = {"name": "새 양조장", "area": "제주시", "town": "한림읍", "lat": 33.4, "lng": 126.3, "drinks": ["오메기술"], "note": " 메모 "}
    created = client.post("/admin/breweries", json=body)
    assert created.status_code == 201
    assert created.json()["note"] == "메모"  # 앞뒤 공백 정리
    names = [b["name"] for b in client.get("/local/breweries").json()["items"]]
    assert "새 양조장" in names


def test_brewery_validation_messages(client, monkeypatch):
    _admin(client, monkeypatch)
    base = {"name": "x", "area": "제주시"}
    assert client.post("/admin/breweries", json={**base, "name": "  "}).status_code == 422  # 빈 이름
    far = client.post("/admin/breweries", json={**base, "lat": 35.0, "lng": 129.0})
    assert far.status_code == 422 and "제주도 밖" in far.json()["detail"]
    half = client.post("/admin/breweries", json={**base, "lat": 33.4})
    assert half.status_code == 422 and "둘 다" in half.json()["detail"]
    unknown = client.post("/admin/breweries", json={**base, "drinks": ["없는술"]})
    assert unknown.status_code == 422 and "없는술" in unknown.json()["detail"]
    assert client.post("/admin/breweries", json={**base, "area": "부산"}).status_code == 422


def test_product_validation_and_update(client, monkeypatch):
    _admin(client, monkeypatch)
    bad_month = client.put("/admin/products/tangerine", json={"name": "감귤", "kind": "과일", "months": [13]})
    assert bad_month.status_code == 422
    no_credit = client.put("/admin/products/tangerine", json={"name": "감귤", "kind": "과일", "image_url": "https://x.org/a.jpg"})
    assert no_credit.status_code == 422 and "출처" in no_credit.json()["detail"]
    ok = client.put("/admin/products/tangerine", json={"name": "한라봉", "kind": "과일", "months": [2, 3]})
    assert ok.status_code == 200 and ok.json()["name"] == "한라봉"
    assert client.put("/admin/products/없는id", json={"name": "a", "kind": "b"}).status_code == 404


def test_hidden_item_leaves_public_lists_but_stays_in_admin(client, monkeypatch):
    _admin(client, monkeypatch)
    assert client.put("/admin/drinks/omegi/hidden", json={"hidden": True}).status_code == 200
    assert [d["id"] for d in client.get("/local/drinks").json()["items"]] == ["gosori"]
    admin_items = client.get("/admin/drinks").json()["items"]
    assert len(admin_items) == 2
    assert [i["id"] for i in client.get("/admin/drinks?hidden=true").json()["items"]] == ["omegi"]
    client.put("/admin/drinks/omegi/hidden", json={"hidden": False})  # 되돌리기
    assert len(client.get("/local/drinks").json()["items"]) == 2


def test_hidden_spot_is_gone_from_public_and_plans(client, monkeypatch):
    _admin(client, monkeypatch)
    assert client.put("/admin/spots/1/hidden", json={"hidden": True}).status_code == 200
    assert client.get("/spots/1").status_code == 404
    assert 1 not in [s["id"] for s in client.get("/spots?limit=50").json()["items"]]
    assert client.get("/admin/spots?hidden=true").json()["total"] == 1
    assert client.put("/admin/spots/999/hidden", json={"hidden": True}).status_code == 404
    assert client.put("/admin/spots/abc/hidden", json={"hidden": True}).status_code == 422


def test_spot_theme_toggle(client, monkeypatch):
    _admin(client, monkeypatch)
    on = client.put("/admin/spots/1/theme", json={"on": True}).json()
    assert on["theme_tags"].count("술·특산품") == 1
    again = client.put("/admin/spots/1/theme", json={"on": True}).json()
    assert again["theme_tags"].count("술·특산품") == 1  # 두 번 켜도 한 번만
    assert "술·특산품" not in client.put("/admin/spots/1/theme", json={"on": False}).json()["theme_tags"]


def test_suspend_user_lists_and_blocks(client, monkeypatch, repo):
    _admin(client, monkeypatch)
    done = client.put(f"/admin/users/{OTHER}/suspension", json={"suspended": True, "reason": " 스팸 "})
    assert done.status_code == 200 and done.json()["suspended_reason"] == "스팸"
    users = client.get("/admin/users?suspended=true").json()
    assert [u["email"] for u in users["items"]] == ["a@example.com"]
    assert repo.is_suspended(OTHER)
    client.put(f"/admin/users/{OTHER}/suspension", json={"suspended": False})
    assert not repo.is_suspended(OTHER)
    assert client.get("/admin/users?q=B@EXAMPLE").json()["total"] == 1  # 대소문자 무시


def test_cannot_suspend_self_or_unknown(client, monkeypatch):
    _admin(client, monkeypatch)
    assert client.put(f"/admin/users/{ADMIN_ID}/suspension", json={"suspended": True}).status_code == 422
    assert client.put("/admin/users/nobody/suspension", json={"suspended": True}).status_code == 404


def test_suspended_user_is_blocked_with_403(monkeypatch, repo):
    monkeypatch.setattr(settings, "supabase_url", "https://x.example")
    monkeypatch.setattr(settings, "supabase_service_role_key", "test")
    monkeypatch.setattr(auth.httpx, "get", lambda *a, **k: httpx.Response(200, json={"id": OTHER, "email": "a@example.com"}))
    assert get_current_user("Bearer t", repo).email == "a@example.com"
    repo.set_suspension(OTHER, "스팸")
    try:
        get_current_user("Bearer t", repo)
        raise AssertionError("정지된 사용자가 통과함")
    except auth.HTTPException as error:
        assert error.status_code == 403


# ---------- 관리자는 구글 로그인 + 이메일 인증된 계정만 ----------
def _token_reply(monkeypatch, **extra):
    monkeypatch.setattr(settings, "supabase_url", "https://x.example")
    monkeypatch.setattr(settings, "supabase_service_role_key", "test")
    reply = httpx.Response(200, json={"id": USER_ID, "email": "boss@example.com", **extra})
    monkeypatch.setattr(auth.httpx, "get", lambda *a, **k: reply)


def test_verified_google_login_is_trusted(monkeypatch):
    _token_reply(monkeypatch, email_confirmed_at="2026-01-01T00:00:00Z", app_metadata={"provider": "google"})
    assert get_current_user("Bearer t", FakeRepo()).verified_google is True


def test_unverified_or_email_signup_is_not_trusted(monkeypatch):
    # 이메일 인증을 안 한 계정
    _token_reply(monkeypatch, email_confirmed_at=None, app_metadata={"provider": "google"})
    assert get_current_user("Bearer t", FakeRepo()).verified_google is False
    # 이메일/비밀번호로 가입한 계정(인증을 했더라도 구글이 아님)
    _token_reply(monkeypatch, email_confirmed_at="2026-01-01T00:00:00Z", app_metadata={"provider": "email"})
    assert get_current_user("Bearer t", FakeRepo()).verified_google is False
    # 응답에 정보가 없으면 믿지 않음
    _token_reply(monkeypatch)
    assert get_current_user("Bearer t", FakeRepo()).verified_google is False


def test_admin_email_without_verified_google_is_403(client, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", {"boss@example.com"})
    # 관리자 이메일이지만 구글 인증 계정이 아님(이메일 가입으로 흉내 낸 경우)
    client.app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(id=UUID(USER_ID), email="boss@example.com")
    assert client.get("/admin/me").status_code == 403
    client.app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(
        id=UUID(USER_ID), email="boss@example.com", verified_google=True
    )
    assert client.get("/admin/me").status_code == 200


def test_product_image_source_url_must_be_http(client, monkeypatch):
    _admin(client, monkeypatch)
    base = {"name": "테스트 특산품", "kind": "과일", "months": [1], "image_url": "https://img.example/a.jpg", "image_credit": "출처"}
    bad = client.post("/admin/products", json={**base, "image_source_url": "javascript:alert(1)"})
    assert bad.status_code == 422
    ok = client.post("/admin/products", json={**base, "image_source_url": "https://commons.example/file"})
    assert ok.status_code == 201
