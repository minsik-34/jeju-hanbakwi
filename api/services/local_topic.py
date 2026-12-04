"""내 주제(제주 술 · 특산품)의 일 — 달로 거르기, 술 이름으로 양조장 거르기.

DB 를 부르지 않는 순수한 함수만 둡니다. 그래서 DB 없이 테스트할 수 있습니다.
목록은 routers/local.py 가 repo 에서 받아 여기로 넘깁니다.
"""

import datetime as dt

# 한국은 서머타임이 없어 +9시간으로 고정합니다. (ZoneInfo 는 윈도우에서 tzdata 패키지가 더 필요)
_KST = dt.timezone(dt.timedelta(hours=9))


def current_month(now: dt.datetime | None = None) -> int:
    """한국 시간 기준 이번 달. 배포 서버는 세계 표준시(UTC)라 시간대를 정해 둡니다."""
    return (now or dt.datetime.now(dt.timezone.utc)).astimezone(_KST).month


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
