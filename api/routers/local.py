"""내 주제 주소: 제주 술 · 특산품 (탐라아라길 양조장 과제). 누구나 볼 수 있습니다.

응답마다 notice(학습용 · 음주 안내)를 함께 보냅니다. 화면은 이것을 늘 맨 위에 보여 줍니다.
"""

from fastapi import APIRouter, Depends, Query

from constants import LOCAL_NOTICE
from repo import get_repo
from schemas import BreweryList, DrinkList, GiftList, ProductList, Season
from services.gift import Budget, Recipient, pick_gifts
from services.local_topic import breweries_for, current_month, in_month

router = APIRouter(prefix="/local", tags=["제주 술 · 특산품"])


@router.get("/drinks", response_model=DrinkList)
def list_drinks(repo=Depends(get_repo)):
    return {"notice": LOCAL_NOTICE, "items": repo.list_local_drinks()}


@router.get("/products", response_model=ProductList)
def list_products(month: int | None = Query(default=None, ge=1, le=12), repo=Depends(get_repo)):
    items = in_month(repo.list_local_products(), month)
    return {"notice": LOCAL_NOTICE, "month": month, "items": items}


@router.get("/breweries", response_model=BreweryList)
def list_breweries(drink: str | None = Query(default=None, max_length=30), repo=Depends(get_repo)):
    items = breweries_for(repo.list_local_breweries(), drink)
    return {"notice": LOCAL_NOTICE, "drink": drink, "items": items}


@router.get("/season", response_model=Season)
def season(month: int = Query(ge=1, le=12), repo=Depends(get_repo)):
    """고른 달에 피는 꽃과 제철 특산품을 한 번에."""
    return {
        "notice": LOCAL_NOTICE,
        "month": month,
        "flowers": in_month(repo.list_local_flowers(), month),
        "products": in_month(repo.list_local_products(), month),
    }


@router.get("/gift", response_model=GiftList)
def gift(
    budget: Budget,
    recipient: Recipient,
    drink: bool = False,
    month: int | None = Query(default=None, ge=1, le=12),
    repo=Depends(get_repo),
):
    """선물 고르기. 고르는 일은 services/gift.py 의 순수 함수가 합니다."""
    chosen_month = month or current_month()
    result = pick_gifts(
        repo.list_local_products(),
        repo.list_local_drinks(),
        budget=budget,
        recipient=recipient,
        with_drink=drink,
        month=chosen_month,
    )
    return {"notice": LOCAL_NOTICE, "month": chosen_month, **result}
