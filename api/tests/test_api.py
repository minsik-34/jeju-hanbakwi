"""주소별 동작. docs/api.md 의 약속을 지키는지 확인합니다."""


def test_health_and_meta(client):
    assert client.get("/health").json() == {"status": "ok"}
    meta = client.get("/meta").json()
    assert "바다" in meta["themes"]
    assert "술·특산품" in meta["themes"]  # 내 주제 테마
    assert meta["areas"] == ["제주시", "서귀포시", "동부", "서부"]
    assert "쇼핑" in meta["categories"]


# ---------------------------------------------------------------- 관광지

def test_spots_default_page(client):
    body = client.get("/spots").json()
    assert body["next_cursor"] is None  # 12곳이 한 번에 다 와서 끝
    assert len(body["items"]) == 12
    assert body["total"] == 12
    first = body["items"][0]
    assert set(first) == {"id", "title", "category", "area", "address", "lat", "lng", "image_url", "image_credit", "image_source_url", "overview", "one_liner", "theme_tags", "indoor"}


def _walk(client, **params):
    """next_cursor 를 따라 끝까지 가며 쪽마다 id 를 모읍니다."""
    pages, cursor = [], None
    while True:
        body = client.get("/spots", params={**params, **({"cursor": cursor} if cursor else {})}).json()
        pages.append([s["id"] for s in body["items"]])
        cursor = body["next_cursor"]
        if cursor is None:
            return pages


def test_spots_cursor_paging(client):
    # 주제 장소(5 · 11 · 12)가 앞이라 순서는 5 11 12 | 1 2 3 4 6 7 8 9 10
    assert _walk(client, limit=5) == [[5, 11, 12, 1, 2], [3, 4, 6, 7, 8], [9, 10]]
    first = client.get("/spots", params={"limit": 5}).json()
    assert first["total"] == 12 and first["next_cursor"]
    assert _walk(client, limit=50) == [[5, 11, 12, 1, 2, 3, 4, 6, 7, 8, 9, 10]]  # 한 번에 다 오면 커서 없음


def test_spots_cursor_keeps_place_when_data_changes(client, repo):
    """쪽 번호 방식이면 겹치거나 빠지는 경우 — 커서는 "마지막으로 본 자리 다음"이라 그대로 이어집니다."""
    first = client.get("/spots", params={"limit": 5}).json()
    assert [s["id"] for s in first["items"]] == [5, 11, 12, 1, 2]
    repo.spots = [s for s in repo.spots if s["id"] != 1]  # 이미 본 곳이 사라짐
    repo.spots.append({**repo.spots[0], "id": 13, "title": "새 곳", "theme_tags": []})  # 새 곳이 생김
    rest = client.get("/spots", params={"limit": 5, "cursor": first["next_cursor"]}).json()
    assert [s["id"] for s in rest["items"]] == [3, 4, 6, 7, 8]  # 겹침 · 빠짐 없음
    last = client.get("/spots", params={"limit": 5, "cursor": rest["next_cursor"]}).json()
    assert [s["id"] for s in last["items"]] == [9, 10, 13] and last["next_cursor"] is None


def test_spots_cursor_works_with_search_and_filters(client):
    assert _walk(client, limit=2, area="서부") == [[5, 3], [9, 10]]
    assert _walk(client, limit=1, q="폭포") == [[4]]
    assert _walk(client, limit=2, theme="없는테마") == [[]]  # 결과가 없어도 한 번은 빈 목록으로 끝


def test_spots_search_ignores_case(client, repo):
    repo.spots[0]["title"] = "Seongsan 일출봉"
    assert _walk(client, q="seongsan") == [[1]]
    assert _walk(client, q="SEONGSAN") == [[1]]


def test_spots_bad_cursor_is_rejected(client):
    for bad in ["abc", "!!!", "e30", "eyJyIjo5LCJpIjoxfQ"]:  # 글자 아님 · 빈 객체 · 주제 여부 값이 이상함
        assert client.get("/spots", params={"cursor": bad}).status_code == 422, bad


def test_spots_put_local_theme_first(client):
    ids = [s["id"] for s in client.get("/spots").json()["items"]]
    assert ids[:3] == [5, 11, 12]  # '술·특산품' 태그가 있는 곳 먼저, 그 안에서는 id 순서
    assert ids[3:] == sorted(ids[3:])


def test_spots_filters(client):
    def ids(**params):
        body = client.get("/spots", params=params).json()
        assert body["total"] == len(body["items"])
        return [s["id"] for s in body["items"]]

    assert ids(theme="바다") == [1, 3]
    assert ids(area="제주시") == [11, 12, 7]  # 주제 장소가 먼저
    assert ids(category="문화시설") == [5, 6, 7]
    assert ids(indoor="true", area="동부") == [2, 6]  # 조건을 모두 만족하는 곳만
    assert ids(q="폭포") == [4]
    assert ids(theme="술·특산품") == [5, 11, 12]
    assert ids(theme="없는테마") == []


def test_spots_bad_query_is_rejected(client):
    assert client.get("/spots", params={"limit": 0}).status_code == 422
    assert client.get("/spots", params={"limit": 51}).status_code == 422
    assert client.get("/spots", params={"cursor": "x" * 101}).status_code == 422


def test_spot_detail_and_404(client):
    assert client.get("/spots/1").json()["title"] == "성산일출봉"
    missing = client.get("/spots/9999")
    assert missing.status_code == 404
    assert "detail" in missing.json()
