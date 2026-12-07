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
    assert body["page"] == 1 and body["size"] == 20
    assert len(body["items"]) == 12
    assert body["total"] == 12
    first = body["items"][0]
    assert set(first) == {"id", "title", "category", "area", "address", "lat", "lng", "image_url", "image_credit", "image_source_url", "overview", "one_liner", "theme_tags", "indoor"}


def test_spots_paging(client):
    last = client.get("/spots", params={"page": 3, "size": 5}).json()
    assert [s["id"] for s in last["items"]] == [9, 10]  # 주제 장소(5 · 11 · 12)가 앞으로 가서 끝이 9 · 10
    assert last["total"] == 12
    assert client.get("/spots", params={"page": 4, "size": 5}).json()["items"] == []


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
    assert client.get("/spots", params={"size": 0}).status_code == 422
    assert client.get("/spots", params={"size": 51}).status_code == 422
    assert client.get("/spots", params={"page": 0}).status_code == 422


def test_spot_detail_and_404(client):
    assert client.get("/spots/1").json()["title"] == "성산일출봉"
    missing = client.get("/spots/9999")
    assert missing.status_code == 404
    assert "detail" in missing.json()
