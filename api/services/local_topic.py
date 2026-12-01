"""내 주제(제주 술 · 특산품)의 일 — 달로 거르기, 술 이름으로 양조장 거르기.

DB 를 부르지 않는 순수한 함수만 둡니다. 그래서 DB 없이 테스트할 수 있습니다.
목록은 routers/local.py 가 repo 에서 받아 여기로 넘깁니다.
"""


def in_month(items: list[dict], month: int | None) -> list[dict]:
    """month 가 들어 있는 것만 남깁니다. month 가 없으면 그대로 돌려줍니다.

    겨울 제철(12 · 1 · 2월)처럼 해를 넘는 기간도 달 목록으로 적어 두었으니 "들어 있나"만 보면 됩니다.
    """
    if month is None:
        return items
    return [item for item in items if month in (item.get("months") or [])]


def breweries_for(breweries: list[dict], drink: str | None) -> list[dict]:
    """그 술을 빚는 양조장만 남깁니다. 앞뒤 공백은 무시합니다."""
    if not drink or not drink.strip():
        return breweries
    name = drink.strip()
    return [b for b in breweries if name in (b.get("drinks") or [])]
