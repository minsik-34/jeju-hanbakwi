"""관광지 찜. 없거나 숨긴 관광지는 찜할 수 없고, 목록에서도 뺍니다.

사용자 ID 는 늘 로그인 토큰에서 꺼낸 값만 받습니다(routers/me.py).
"""


class FavoriteSpotNotFound(Exception):
    """없는(또는 숨긴) 관광지를 찜하려 할 때."""


def list_favorite_spots(repo, user_id: str) -> list[dict]:
    """최근에 찜한 순. 그사이 숨기거나 지운 관광지는 뺍니다."""
    spots = (repo.get_spot(spot_id) for spot_id in repo.list_favorite_spot_ids(user_id))
    return [spot for spot in spots if spot is not None]


def add_favorite_spot(repo, user_id: str, spot_id: int) -> None:
    if repo.get_spot(spot_id) is None:
        raise FavoriteSpotNotFound
    repo.add_favorite_spot(user_id, spot_id)


def remove_favorite_spot(repo, user_id: str, spot_id: int) -> None:
    repo.delete_favorite_spot(user_id, spot_id)
