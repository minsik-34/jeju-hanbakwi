"""관리자 주소. 받아 넘기고 돌려주기만 합니다. 모든 주소는 get_admin_user 로 관리자를 확인합니다.

지우기는 없고 숨기기만 있습니다. 규칙 확인과 일은 services/admin.py 가 합니다.
"""

from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import ValidationError

from auth import AuthenticatedUser, get_admin_user
from repo import AdminSetupMissing, ReviewsSetupMissing, get_repo
from config import settings
from schemas import (
    AdminAiPlan,
    AdminAiRequest,
    AdminApplyRequest,
    AdminApplyResponse,
    AdminList,
    BreweryInput,
    DrinkInput,
    HiddenRequest,
    ProductInput,
    SuspensionRequest,
    ThemeRequest,
)
from services import admin as service
from services import admin_ai, reviews

router = APIRouter(prefix="/admin", tags=["관리자"], dependencies=[Depends(get_admin_user)])

LocalKind = Literal["breweries", "drinks", "products"]
INPUTS = {"breweries": BreweryInput, "drinks": DrinkInput, "products": ProductInput}


def _run(work):
    """서비스의 오류를 HTTP 상태로 바꿉니다."""
    try:
        return work()
    except service.AdminInvalid as error:
        raise HTTPException(status_code=422, detail=str(error)) from error
    except service.AdminNotFound:
        raise HTTPException(status_code=404, detail="없는 항목입니다.") from None
    except AdminSetupMissing:
        raise HTTPException(
            status_code=503, detail="009_admin.sql 을 아직 실행하지 않았습니다. Supabase SQL Editor 에서 실행해 주세요."
        ) from None


def _body(kind: str, body: dict) -> dict:
    """본문을 그 종류의 규칙으로 확인합니다(종류마다 칸이 달라 경로의 kind 로 고름)."""
    try:
        return INPUTS[kind].model_validate(body).model_dump()
    except ValidationError as error:
        problems = "; ".join(f"{'.'.join(map(str, e['loc']))}: {e['msg']}" for e in error.errors())
        raise HTTPException(status_code=422, detail=problems) from None


@router.get("/me")
def admin_me(user: AuthenticatedUser = Depends(get_admin_user)):
    return {"id": str(user.id), "email": user.email, "admin": True}


@router.post("/ai/plan", response_model=AdminAiPlan)
def ai_plan(body: AdminAiRequest, repo=Depends(get_repo)):
    """말로 시킨 일을 할 일 목록으로 바꿔 미리 보여 줍니다. DB 는 바뀌지 않습니다."""
    try:
        return admin_ai.plan(body.text, repo, settings.gemini_api_key)
    except admin_ai.AdminAiError as error:
        raise HTTPException(status_code=503, detail=str(error)) from error


@router.post("/ai/apply", response_model=AdminApplyResponse)
def ai_apply(body: AdminApplyRequest, repo=Depends(get_repo)):
    """확인한 할 일을 다시 검사해 반영합니다."""
    return {"results": _run(lambda: admin_ai.apply(body.actions, repo))}


@router.get("/{kind}", response_model=AdminList)
def list_items(
    kind: Literal["breweries", "drinks", "products", "spots", "users", "reviews"],
    q: str | None = Query(default=None, max_length=50),
    hidden: bool | None = None,
    suspended: bool | None = None,
    cursor: str | None = Query(default=None, max_length=200),
    limit: int = Query(20, ge=1, le=50),
    repo=Depends(get_repo),
):
    flag = suspended if kind == "users" else hidden
    items, next_cursor, total = _run(lambda: service.list_items(repo, kind, q, flag, cursor, limit))
    return {"items": items, "total": total, "next_cursor": next_cursor}


@router.post("/{kind}", status_code=201)
def create_item(kind: LocalKind, body: dict, repo=Depends(get_repo)):
    return _run(lambda: service.create_item(repo, kind, _body(kind, body)))


@router.put("/reviews/{review_id}/hidden")
def hide_review(review_id: int, body: HiddenRequest, repo=Depends(get_repo)):
    try:
        return reviews.set_hidden(repo, review_id, body.hidden)
    except reviews.ReviewNotFound:
        raise HTTPException(status_code=404, detail="없는 후기입니다.") from None
    except ReviewsSetupMissing:
        raise HTTPException(
            status_code=503, detail="010_reviews.sql 을 아직 실행하지 않았습니다. Supabase SQL Editor 에서 실행해 주세요."
        ) from None


@router.put("/{kind}/{item_id}/hidden")
def hide_item(
    kind: Literal["breweries", "drinks", "products", "spots"], item_id: str, body: HiddenRequest, repo=Depends(get_repo)
):
    key = _spot_id(item_id) if kind == "spots" else item_id
    return _run(lambda: service.set_hidden(repo, kind, key, body.hidden))


@router.put("/spots/{spot_id}/theme")
def spot_theme(spot_id: int, body: ThemeRequest, repo=Depends(get_repo)):
    return _run(lambda: service.set_spot_theme(repo, spot_id, body.on))


@router.put("/users/{user_id}/suspension")
def user_suspension(
    user_id: str,
    body: SuspensionRequest,
    admin: AuthenticatedUser = Depends(get_admin_user),
    repo=Depends(get_repo),
):
    return _run(lambda: service.set_suspension(repo, str(admin.id), user_id, body.suspended, body.reason))


@router.put("/{kind}/{item_id}")
def update_item(kind: LocalKind, item_id: str, body: dict, repo=Depends(get_repo)):
    return _run(lambda: service.update_item(repo, kind, item_id, _body(kind, body)))


def _spot_id(text: str) -> int:
    if not text.isdigit():
        raise HTTPException(status_code=422, detail="관광지 id 는 숫자입니다.")
    return int(text)
