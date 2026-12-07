"""관광지 목록의 일 — 조건으로 거르기, 내 주제 장소를 앞으로, 커서로 이어 주기.

DB 를 부르지 않는 순수한 함수만 둡니다. 관광지가 몇십~몇백 곳이라 통째로 받아 여기서 거릅니다.
"""

import base64
import json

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
    word = (q or "").strip().lower()
    result = []
    for spot in spots:
        if word and word not in f"{spot.get('title', '')} {spot.get('one_liner') or ''}".lower():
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
    return sorted(spots, key=sort_key)


def sort_key(spot: dict) -> tuple[int, int]:
    """정렬 순서이자 커서의 자리: (주제 장소면 0, 아니면 1, id)."""
    return (0 if is_local(spot) else 1, spot.get("id", 0))


def encode_cursor(spot: dict) -> str:
    """마지막으로 준 곳의 자리를 글자로. 속을 읽을 수 없게 base64 로 감쌉니다."""
    rank, spot_id = sort_key(spot)
    raw = json.dumps({"r": rank, "i": spot_id}, separators=(",", ":"))
    return base64.urlsafe_b64encode(raw.encode()).decode().rstrip("=")


def decode_cursor(text: str) -> tuple[int, int]:
    """글자 → 자리. 이상한 글자면 ValueError."""
    try:
        data = json.loads(base64.urlsafe_b64decode(text + "=" * (-len(text) % 4)))
        rank, spot_id = int(data["r"]), int(data["i"])
    except (ValueError, KeyError, TypeError):
        raise ValueError("cursor 가 올바르지 않아요.") from None
    if rank not in (0, 1):
        raise ValueError("cursor 가 올바르지 않아요.")
    return rank, spot_id


def search_spots(repo, cursor: str | None, limit: int, **filters) -> tuple[list[dict], str | None, int]:
    """GET /spots 의 일: 거르고 → 주제 장소를 앞으로 → 커서 다음부터 limit 개.

    쪽 번호 대신 "마지막으로 본 자리(주제 여부, id)보다 뒤"를 찾으므로,
    받는 사이에 관광지가 더해지거나 숨겨져도 겹치거나 빠지지 않습니다.
    → (목록, 다음 커서 또는 None, 조건에 맞는 전체 개수)
    """
    found = local_first(filter_spots(repo.list_all_spots(), **filters))
    if cursor:
        after = decode_cursor(cursor)
        found_after = [spot for spot in found if sort_key(spot) > after]
    else:
        found_after = found
    items = found_after[:limit]
    next_cursor = encode_cursor(items[-1]) if len(found_after) > limit else None
    return items, next_cursor, len(found)
