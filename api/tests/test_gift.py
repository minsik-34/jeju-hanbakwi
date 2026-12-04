"""선물 고르기 순수 함수와 주소 테스트. 자료는 tests/fakes.py 의 특산품 · 술."""

from services.gift import pick_gifts
from tests.fakes import DRINKS, PRODUCTS


def _pick(**kwargs):
    options = {"budget": "mid", "recipient": "친구", "with_drink": False, "month": 12} | kwargs
    return pick_gifts([dict(p) for p in PRODUCTS], [dict(d) for d in DRINKS], **options)


def test_budget_decides_count_and_only_in_season_products():
    assert len(_pick(budget="small")["items"]) == 1
    # 12월 제철은 감귤 · 흑돼지 두 가지뿐이라 big(3개)이어도 2개
    big = _pick(budget="big")["items"]
    assert [i["id"] for i in big] == ["tangerine", "blackpork"]
    assert all("고사리" != i["name"] for i in big)


def test_recipient_taste_orders_products():
    # 부모님은 수산물 · 차 · 버섯 · 과일 순 → 감귤(과일)이 흑돼지(축산물)보다 먼저
    assert _pick(recipient="부모님", budget="small")["items"][0]["id"] == "tangerine"


def test_drink_is_added_and_matches_recipient():
    items = _pick(recipient="부모님", with_drink=True)["items"]
    assert items[0]["type"] == "drink"
    assert items[0]["id"] == "omegi"  # 약주를 먼저
    assert "19세" in items[0]["reason"]
    assert len(items) == 2


def test_no_drink_for_child_even_if_asked():
    result = _pick(recipient="아이", with_drink=True)
    assert all(i["type"] == "product" for i in result["items"])
    assert "술은 넣지 않았어요" in result["note"]


def test_note_when_nothing_in_season():
    result = pick_gifts([], [], budget="small", recipient="친구", with_drink=False, month=6)
    assert result["items"] == []
    assert "제철인 특산품이 없어요" in result["note"]


def test_gift_endpoint(client):
    body = client.get("/local/gift", params={"budget": "big", "recipient": "동료", "drink": "true", "month": 12}).json()
    assert body["month"] == 12
    assert body["notice"]
    assert [i["type"] for i in body["items"]] == ["drink", "product", "product"]
    assert "가격은 자료에 없어" in body["note"]


def test_gift_endpoint_rejects_unknown_choices(client):
    assert client.get("/local/gift", params={"budget": "huge", "recipient": "친구"}).status_code == 422
    assert client.get("/local/gift", params={"budget": "mid", "recipient": "사장님"}).status_code == 422
    assert client.get("/local/gift", params={"budget": "mid"}).status_code == 422
