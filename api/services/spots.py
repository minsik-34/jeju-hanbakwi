"""관광지 목록의 일 — 조건으로 거르기, 내 주제 장소를 앞으로, 쪽 나누기.

DB 를 부르지 않는 순수한 함수만 둡니다. 관광지가 몇십~몇백 곳이라 통째로 받아 여기서 거릅니다.
"""

from constants import THEME_LOCAL


def is_local(spot: dict) -> bool:
    """내 주제(제주 술 · 특산품)와 이어지는 곳인지."""
    return THEME_LOCAL in (spot.get("theme_tags") or [])


def filter_spots(
    spots: list[dict],
    q: str | None = None,
    theme: str | None = None,
    area: str | None = None,
    category: str | None = None,
    indoor: bool | None = None,
) -> list[dict]:
    """주어진 조건에 모두 맞는 곳만 남깁니다. 비어 있는 조건은 건너뜁니다."""
    word = (q or "").strip()
    result = []
    for spot in spots:
        if word and word not in f"{spot.get('title', '')} {spot.get('one_liner') or ''}":
            continue
        if theme and theme not in (spot.get("theme_tags") or []):
            continue
        if area and spot.get("area") != area:
            continue
        if category and spot.get("category") != category:
            continue
        if indoor is not None and spot.get("indoor") != indoor:
            continue
        result.append(spot)
    return result


def local_first(spots: list[dict]) -> list[dict]:
    """주제 장소를 앞으로. 같은 무리 안에서는 id 순서를 지킵니다."""
    return sorted(spots, key=lambda spot: (not is_local(spot), spot.get("id", 0)))


def page_of(spots: list[dict], page: int, size: int) -> list[dict]:
    start = (page - 1) * size
    return spots[start : start + size]


def search_spots(repo, page: int, size: int, **filters) -> tuple[list[dict], int]:
    """GET /spots 의 일: 거르고 → 주제 장소를 앞으로 → 쪽 나누기. → (그 쪽 목록, 전체 개수)"""
    found = local_first(filter_spots(repo.list_all_spots(), **filters))
    return page_of(found, page, size), len(found)
