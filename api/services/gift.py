"""선물 고르기 — 예산 · 받는 사람 · 술 포함 여부로 제철 특산품 · 전통주 조합을 고릅니다.

DB 를 부르지 않는 순수한 함수입니다. 목록은 routers/local.py 가 repo 에서 받아 넘깁니다.
가격 자료가 없어서 예산은 "몇 개를 고를까"로만 씁니다. (자료에 없는 가격을 지어내지 않기)
"""

from typing import Literal

Budget = Literal["small", "mid", "big"]
Recipient = Literal["부모님", "친구", "동료", "아이"]

# 예산 → 고를 개수
BUDGET_COUNT: dict[str, int] = {"small": 1, "mid": 2, "big": 3}

# 받는 사람이 좋아할 만한 특산품 종류(앞일수록 먼저). 목록에 없는 종류는 맨 뒤.
PRODUCT_TASTE: dict[str, list[str]] = {
    "부모님": ["수산물", "차", "버섯", "과일"],
    "친구": ["과일", "견과", "떡"],
    "동료": ["과일", "차", "견과"],  # 나눠 먹기 좋은 것
    "아이": ["과일", "떡", "견과"],
}

# 받는 사람에게 어울리는 술 종류 낱말(Drink.kind 에 들어 있으면 먼저)
DRINK_TASTE: dict[str, list[str]] = {
    "부모님": ["약주", "증류식"],
    "친구": ["과실주", "맥주", "탁주"],
    "동료": ["과실주", "약주"],
    "아이": [],
}


def _rank(kind: str, taste: list[str]) -> int:
    return next((i for i, word in enumerate(taste) if word in kind), len(taste))


def pick_gifts(
    products: list[dict],
    drinks: list[dict],
    *,
    budget: str,
    recipient: str,
    with_drink: bool,
    month: int,
) -> dict:
    """{"items": [...], "note": str} 를 돌려줍니다. items 의 한 줄은 type · id · name · kind · reason."""
    count = BUDGET_COUNT[budget]
    notes = ["가격은 자료에 없어 예산은 고르는 개수(1~3개)로만 맞췄어요. 값은 가게에서 확인하세요."]
    items: list[dict] = []

    if with_drink and recipient == "아이":
        notes.append("아이에게 주는 선물이라 술은 넣지 않았어요.")
    elif with_drink and drinks:
        taste = DRINK_TASTE[recipient]
        # sorted 는 순위가 같으면 DB 순서를 지킵니다.
        drink = sorted(drinks, key=lambda d: _rank(d.get("kind", ""), taste))[0]
        items.append(
            {
                "type": "drink",
                "id": drink["id"],
                "name": drink["name"],
                "kind": drink.get("kind", ""),
                "reason": f"{recipient}께 어울리는 {drink.get('kind', '제주 술')}이에요. 술은 만 19세 이상에게만 선물하세요.",
            }
        )

    taste = PRODUCT_TASTE[recipient]
    in_season = [p for p in products if month in (p.get("months") or [])]
    ranked = sorted(in_season, key=lambda p: _rank(p.get("kind", ""), taste))
    for product in ranked[: max(count - len(items), 0)]:
        items.append(
            {
                "type": "product",
                "id": product["id"],
                "name": product["name"],
                "kind": product.get("kind", ""),
                "reason": f"{month}월 제철 {product.get('kind', '특산품')}이에요. {product.get('note', '')}".strip(),
            }
        )

    if not any(item["type"] == "product" for item in items) and count > len(items):
        notes.append(f"{month}월이 제철인 특산품이 없어요. 다른 달을 골라 보세요.")
    return {"items": items, "note": " ".join(notes)}
