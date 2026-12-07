"""관리자의 일 — 목록 · 검색 · 만들기 · 고치기 · 숨기기 · 사용자 정지.

DB 는 repo 의 admin_* 함수로만 만지고, 입력을 확인하는 규칙(제주 안 좌표, 없는 술 이름 등)은 여기 둡니다.
지우기는 없습니다. 잘못 올린 것은 숨겨서(hidden) 공개 목록에서 뺍니다.
"""

import base64
import json
import uuid

from pydantic import ValidationError

from constants import THEME_LOCAL
from schemas import BreweryInput, DrinkInput, ProductInput

INPUTS = {"breweries": BreweryInput, "drinks": DrinkInput, "products": ProductInput}

TABLES = {
    "breweries": "local_breweries",
    "drinks": "local_drinks",
    "products": "local_products",
    "spots": "spots",
}
# 검색이 훑는 칸
SEARCH_FIELDS = {
    "breweries": ("name", "town", "area", "note"),
    "drinks": ("name", "kind", "story"),
    "products": ("name", "kind", "area", "note"),
    "spots": ("title", "one_liner", "address"),
    "users": ("email",),
    "reviews": ("body", "spot_title"),
}
# 제주도가 들어가는 대략의 네모. 이 밖의 좌표는 잘못 넣은 것으로 봅니다.
JEJU_LAT = (33.0, 33.6)
JEJU_LNG = (126.1, 127.0)


def author_name(user_id: str) -> str:
    """사용자 ID 의 끝 4자리(16진수)로 만든 익명 이름. 같은 사용자는 늘 같은 이름입니다(후기에 씀)."""
    return f"제주 여행자 {int(user_id.replace('-', '')[-4:], 16) % 10000:04d}"


class AdminInvalid(Exception):
    """입력이 규칙에 맞지 않음 → 422. 메시지는 화면에 그대로 보여 줍니다."""


class AdminNotFound(Exception):
    """그 id 가 없음 → 404."""


def sort_key(kind: str, item: dict) -> list:
    """화면 순서이자 커서의 자리."""
    if kind == "spots":
        return [item["id"]]
    if kind == "reviews":
        return [-item["id"]]  # 최신(번호 큰 것)이 먼저 오도록
    if kind == "users":
        return [item.get("created_at", ""), item["id"]]
    return [item.get("sort_order", 0), item["id"]]


def encode_cursor(key: list) -> str:
    return base64.urlsafe_b64encode(json.dumps(key, separators=(",", ":")).encode()).decode().rstrip("=")


def decode_cursor(text: str) -> list:
    try:
        key = json.loads(base64.urlsafe_b64decode(text + "=" * (-len(text) % 4)))
    except ValueError as error:  # 깨진 base64 · JSON 모두 ValueError 의 한 갈래
        raise AdminInvalid("cursor 가 올바르지 않습니다.") from error
    if not isinstance(key, list) or not key:
        raise AdminInvalid("cursor 가 올바르지 않습니다.")
    return key


def _all_items(repo, kind: str) -> list[dict]:
    if kind == "reviews":
        titles = {spot["id"]: spot["title"] for spot in repo.admin_list("spots")}
        return [
            {**row, "spot_title": titles.get(row["spot_id"], ""), "author": author_name(str(row["user_id"]))}
            for row in repo.admin_list_reviews()
        ]
    if kind != "users":
        return repo.admin_list(TABLES[kind])
    suspended = repo.list_suspensions()
    return [
        {**user, "suspended": user["id"] in suspended, "suspended_reason": suspended.get(user["id"], "")}
        for user in repo.list_auth_users()
    ]


def list_items(repo, kind: str, q: str | None, flag: bool | None, cursor: str | None, limit: int):
    """→ (이번 쪽, 다음 cursor 또는 None, 조건에 맞는 전체 개수). flag 는 숨김(사용자는 정지) 여부로 거릅니다."""
    word = (q or "").strip().lower()
    flag_name = "suspended" if kind == "users" else "hidden"
    found = []
    for item in _all_items(repo, kind):
        if word and word not in " ".join(str(item.get(f) or "") for f in SEARCH_FIELDS[kind]).lower():
            continue
        if flag is not None and bool(item.get(flag_name)) != flag:
            continue
        found.append(item)
    found.sort(key=lambda item: sort_key(kind, item))
    total = len(found)  # cursor 와 상관없이 조건에 맞는 모든 항목의 수
    if cursor:
        after = decode_cursor(cursor)
        try:
            found = [item for item in found if sort_key(kind, item) > after]
        except TypeError as error:  # 다른 종류의 cursor
            raise AdminInvalid("cursor 가 올바르지 않습니다.") from error
    page = found[:limit]
    next_cursor = encode_cursor(sort_key(kind, page[-1])) if len(found) > limit else None
    return page, next_cursor, total


# ---------- 입력 확인 ----------
def parse_input(kind: str, data: dict) -> dict:
    """칸 하나하나의 모양(이름 길이, 지역 값 등)을 그 종류의 입력 규칙으로 확인합니다."""
    try:
        return INPUTS[kind].model_validate(data).model_dump()
    except ValidationError as error:
        raise AdminInvalid("; ".join(f"{'.'.join(map(str, e['loc']))}: {e['msg']}" for e in error.errors())) from None


def _check(kind: str, data: dict, repo, extra_drinks: tuple[str, ...] = ()) -> dict:
    """칸 사이의 규칙(좌표 쌍 · 제주 안 · 등록된 술 · 제철 달 · 사진 출처)을 확인합니다."""
    if kind == "breweries":
        lat, lng = data.get("lat"), data.get("lng")
        if (lat is None) != (lng is None):
            raise AdminInvalid("위도와 경도는 둘 다 넣거나 둘 다 비워 주세요.")
        if lat is not None and not (JEJU_LAT[0] <= lat <= JEJU_LAT[1] and JEJU_LNG[0] <= lng <= JEJU_LNG[1]):
            raise AdminInvalid("좌표가 제주도 밖입니다. 위도 33.0~33.6, 경도 126.1~127.0 안으로 넣어 주세요.")
        known = {drink["name"] for drink in repo.admin_list("local_drinks")} | set(extra_drinks)
        unknown = [name for name in data.get("drinks", []) if name not in known]
        if unknown:
            raise AdminInvalid(f"등록되지 않은 술입니다: {', '.join(unknown)}. 술을 먼저 등록해 주세요.")
    if kind == "products":
        if any(not 1 <= month <= 12 for month in data.get("months", [])):
            raise AdminInvalid("제철 달은 1~12 사이로 넣어 주세요.")
        url = data.get("image_url")
        if url:
            if not url.startswith(("http://", "https://")):
                raise AdminInvalid("사진 주소는 http 또는 https 로 시작해야 합니다.")
            if not data.get("image_credit"):
                raise AdminInvalid("사진을 넣으면 출처(image_credit)도 적어 주세요.")
        # 화면에서 누르는 링크가 되므로 javascript: 같은 주소는 막습니다(저장형 XSS 예방).
        source_url = data.get("image_source_url")
        if source_url and not source_url.startswith(("http://", "https://")):
            raise AdminInvalid("사진 원본 주소는 http 또는 https 로 시작해야 합니다.")
    return data


def create_item(repo, kind: str, data: dict) -> dict:
    data = _check(kind, data, repo)
    rows = repo.admin_list(TABLES[kind])
    row = {
        **data,
        "id": f"{kind[0]}-{uuid.uuid4().hex[:8]}",
        "sort_order": max((r.get("sort_order", 0) for r in rows), default=0) + 1,
    }
    return repo.admin_insert(TABLES[kind], row)


def update_item(repo, kind: str, item_id: str, data: dict) -> dict:
    if repo.admin_get(TABLES[kind], item_id) is None:
        raise AdminNotFound
    return repo.admin_update(TABLES[kind], item_id, _check(kind, data, repo))


def set_hidden(repo, kind: str, item_id, hidden: bool) -> dict:
    if repo.admin_get(TABLES[kind], item_id) is None:
        raise AdminNotFound
    return repo.admin_update(TABLES[kind], item_id, {"hidden": hidden})


def set_spot_theme(repo, spot_id: int, on: bool) -> dict:
    spot = repo.admin_get("spots", spot_id)
    if spot is None:
        raise AdminNotFound
    tags = [tag for tag in spot.get("theme_tags") or [] if tag != THEME_LOCAL]
    return repo.admin_update("spots", spot_id, {"theme_tags": tags + [THEME_LOCAL] if on else tags})


def set_suspension(repo, admin_id: str, user_id: str, suspended: bool, reason: str) -> dict:
    if user_id == admin_id:
        raise AdminInvalid("자기 자신은 정지할 수 없습니다.")
    user = next((u for u in repo.list_auth_users() if u["id"] == user_id), None)
    if user is None:
        raise AdminNotFound
    reason = reason.strip() if suspended else ""
    if suspended:
        repo.set_suspension(user_id, reason)
    else:
        repo.clear_suspension(user_id)
    return {**user, "suspended": suspended, "suspended_reason": reason}
