"""내 주제(제주 술 · 특산품) 주소. docs/api.md 의 "제주 술 · 특산품" 절을 지키는지 확인합니다."""

from constants import LOCAL_NOTICE
from services.local_topic import breweries_for, in_month


# ---------------------------------------------------------------- 순수 함수

def test_in_month_keeps_only_that_month():
    items = [{"months": [12, 1, 2]}, {"months": [4, 5]}, {"months": []}]
    assert in_month(items, 1) == [{"months": [12, 1, 2]}]   # 해를 넘는 겨울 제철
    assert in_month(items, 7) == []
    assert in_month(items, None) == items                    # 달을 안 고르면 전체


def test_breweries_for_matches_exact_drink_name():
    rows = [{"drinks": ["오메기술", "고소리술"]}, {"drinks": ["감귤 와인"]}]
    assert breweries_for(rows, " 고소리술 ") == [rows[0]]    # 앞뒤 공백은 무시
    assert breweries_for(rows, "오메기") == []               # 이름 일부로는 찾지 않음
    assert breweries_for(rows, "") == rows


# ---------------------------------------------------------------- 주소

def test_drinks_with_notice(client):
    body = client.get("/local/drinks").json()
    assert body["notice"] == LOCAL_NOTICE
    assert "만 19세" in body["notice"] and "운전" in body["notice"]   # 기업의 조건: 음주 안내
    assert [d["name"] for d in body["items"]] == ["오메기술", "고소리술"]
    assert set(body["items"][0]) == {"id", "name", "kind", "strength", "story", "taste", "pairing"}


def test_products_by_month(client):
    assert len(client.get("/local/products").json()["items"]) == 3
    body = client.get("/local/products", params={"month": 1}).json()
    assert body["month"] == 1
    assert [p["id"] for p in body["items"]] == ["tangerine", "blackpork"]
    assert [p["id"] for p in client.get("/local/products", params={"month": 5}).json()["items"]] == ["gosari", "blackpork"]


def test_products_carry_image_fields(client):
    items = {p["id"]: p for p in client.get("/local/products").json()["items"]}
    assert items["tangerine"]["image_url"].startswith("https://")
    assert items["tangerine"]["image_credit"] == "Wikimedia Commons · CC0"
    # 사진이 없는 특산품도 칸은 오고 값은 null (화면은 대체 그림)
    assert items["gosari"]["image_url"] is None and items["gosari"]["image_credit"] is None


def test_breweries_by_drink(client):
    assert len(client.get("/local/breweries").json()["items"]) == 2
    body = client.get("/local/breweries", params={"drink": "감귤 와인"}).json()
    assert body["drink"] == "감귤 와인"
    assert [b["id"] for b in body["items"]] == ["b"]
    assert client.get("/local/breweries", params={"drink": "없는 술"}).json()["items"] == []


def test_season_flowers_and_products(client):
    body = client.get("/local/season", params={"month": 3}).json()
    assert body["month"] == 3 and body["notice"] == LOCAL_NOTICE
    assert [f["name"] for f in body["flowers"]] == ["동백", "유채"]
    assert [p["id"] for p in body["products"]] == ["blackpork"]


def test_bad_month_is_rejected(client):
    assert client.get("/local/season").status_code == 422           # 달은 꼭 골라야 함
    assert client.get("/local/season", params={"month": 0}).status_code == 422
    assert client.get("/local/season", params={"month": 13}).status_code == 422
    assert client.get("/local/products", params={"month": 13}).status_code == 422
