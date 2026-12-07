"""관광지 후기. 목록(평균 별점 · 커서), 내 후기 쓰기 · 지우기, 관리자 숨기기.

후기에는 이메일 · 사용자 ID 를 싣지 않고, 사용자마다 늘 같은 익명 이름("제주 여행자 1234")만 보여 줍니다.
"""

from services.admin import AdminInvalid, decode_cursor, encode_cursor


class SpotNotFound(Exception):
    """없거나 숨긴 관광지 → 404."""


class ReviewNotFound(Exception):
    """없는 후기 → 404."""


def author_name(user_id: str) -> str:
    """사용자 ID 의 끝 4자리(16진수)로 만든 익명 이름. 같은 사용자는 늘 같은 이름입니다."""
    return f"제주 여행자 {int(user_id.replace('-', '')[-4:], 16) % 10000:04d}"


def _public(row: dict) -> dict:
    return {
        "id": row["id"],
        "author": author_name(str(row["user_id"])),
        "rating": row["rating"],
        "body": row["body"],
        "created_at": str(row["created_at"]),
    }


def _require_spot(repo, spot_id: int) -> None:
    if repo.get_spot(spot_id) is None:
        raise SpotNotFound


def list_reviews(repo, spot_id: int, cursor: str | None, limit: int):
    """→ (이번 쪽, 다음 cursor 또는 None, 전체 개수, 평균 별점 또는 None). 잘못된 cursor 는 ValueError."""
    _require_spot(repo, spot_id)
    rows = sorted(repo.list_reviews(spot_id), key=lambda r: r["id"], reverse=True)
    total = len(rows)
    average = round(sum(r["rating"] for r in rows) / total, 1) if total else None
    if cursor:
        try:
            after = decode_cursor(cursor)
            rows = [r for r in rows if r["id"] < after[0]]
        except (AdminInvalid, TypeError) as error:
            raise ValueError("cursor 가 올바르지 않습니다.") from error
    page = rows[:limit]
    next_cursor = encode_cursor([page[-1]["id"]]) if len(rows) > limit else None
    return [_public(r) for r in page], next_cursor, total, average


def my_review(repo, user_id: str, spot_id: int):
    row = repo.get_review(user_id, spot_id)
    if row is None:
        raise ReviewNotFound
    return {**_public(row), "hidden": bool(row.get("hidden"))}


def write_review(repo, user_id: str, spot_id: int, rating: int, body: str):
    """→ (후기, 새로 만들었는지)"""
    _require_spot(repo, spot_id)
    row, created = repo.save_review(user_id, spot_id, rating, body)
    return {**_public(row), "hidden": bool(row.get("hidden"))}, created


def remove_review(repo, user_id: str, spot_id: int) -> None:
    repo.delete_review(user_id, spot_id)


def set_hidden(repo, review_id: int, hidden: bool) -> dict:
    row = repo.set_review_hidden(review_id, hidden)
    if row is None:
        raise ReviewNotFound
    return {"id": row["id"], "spot_id": row.get("spot_id"), "hidden": bool(row.get("hidden"))}
