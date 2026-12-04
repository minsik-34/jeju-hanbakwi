"""술 · 특산품 찜 — 찜한 (종류, id) 를 DB 의 술 · 특산품 이름과 이어 붙입니다.

표에는 (종류, id) 만 있어서, 없는 것을 찜하지 못하게 여기서 확인합니다.
사용자 ID 는 늘 로그인 토큰에서 꺼낸 값만 받습니다(routers/me.py).
"""


class LocalItemNotFound(Exception):
    """없는 술 · 특산품을 찜하려 할 때."""


def _catalog(repo) -> dict[tuple[str, str], dict]:
    catalog = {("drink", d["id"]): d for d in repo.list_local_drinks()}
    catalog.update({("product", p["id"]): p for p in repo.list_local_products()})
    return catalog


def list_favorites(repo, user_id: str) -> list[dict]:
    """최근에 찜한 순. 그사이 자료에서 지워진 것은 뺍니다."""
    catalog = _catalog(repo)
    items = []
    for row in repo.list_local_favorites(user_id):
        item = catalog.get((row["item_type"], row["item_id"]))
        if item:
            items.append({"type": row["item_type"], "id": item["id"], "name": item["name"], "kind": item.get("kind", "")})
    return items


def add_favorite(repo, user_id: str, item_type: str, item_id: str) -> None:
    if (item_type, item_id) not in _catalog(repo):
        raise LocalItemNotFound
    repo.add_local_favorite(user_id, item_type, item_id)


def remove_favorite(repo, user_id: str, item_type: str, item_id: str) -> None:
    repo.delete_local_favorite(user_id, item_type, item_id)
