"""관광지 주소: 선택지, 목록(쪽 나눔), 상세. 누구나 볼 수 있습니다."""

from fastapi import APIRouter, Depends, HTTPException, Query, Request

from constants import AREAS, CATEGORIES, THEMES
from repo import get_repo
from schemas import Meta, ReviewList, Spot, SpotList
from services.photos import with_photo_address, with_photo_addresses
from services.reviews import SpotNotFound, list_reviews
from services.spots import search_spots

router = APIRouter(tags=["관광지"])


@router.get("/meta", response_model=Meta)
def meta():
    return {"themes": THEMES, "areas": AREAS, "categories": CATEGORIES}


@router.get("/spots", response_model=SpotList)
def list_spots(
    request: Request,
    q: str | None = Query(default=None, max_length=50),
    theme: str | None = None,
    area: str | None = None,
    category: str | None = None,
    indoor: bool | None = None,
    cursor: str | None = Query(default=None, max_length=100),
    limit: int = Query(default=20, ge=1, le=50),
    repo=Depends(get_repo),
):
    try:
        items, next_cursor, total = search_spots(
            repo, cursor, limit, q=q, theme=theme, area=area, category=category, indoor=indoor
        )
    except ValueError as error:
        raise HTTPException(status_code=422, detail=str(error)) from error
    return {"items": with_photo_addresses(items, request), "total": total, "next_cursor": next_cursor}


@router.get("/spots/{spot_id}", response_model=Spot)
def get_spot(spot_id: int, request: Request, repo=Depends(get_repo)):
    spot = repo.get_spot(spot_id)
    if spot is None:
        raise HTTPException(status_code=404, detail="관광지를 찾을 수 없습니다.")
    return with_photo_address(spot, request)


@router.get("/spots/{spot_id}/reviews", response_model=ReviewList)
def spot_reviews(
    spot_id: int,
    cursor: str | None = Query(default=None, max_length=100),
    limit: int = Query(default=20, ge=1, le=50),
    repo=Depends(get_repo),
):
    try:
        items, next_cursor, total, average = list_reviews(repo, spot_id, cursor, limit)
    except SpotNotFound:
        raise HTTPException(status_code=404, detail="관광지를 찾을 수 없습니다.") from None
    except ValueError as error:
        raise HTTPException(status_code=422, detail=str(error)) from error
    return {"items": items, "total": total, "average": average, "next_cursor": next_cursor}
