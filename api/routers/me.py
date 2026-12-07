"""로그인한 사용자 본인의 주소. 받은 요청을 서비스에 넘기고 결과를 돌려주기만 합니다.

사용자 ID 는 요청 본문이 아니라 로그인 토큰(get_current_user)에서만 꺼냅니다.
"""

from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Request, Response

from auth import AuthenticatedUser, get_current_user
from repo import ReviewsSetupMissing, get_repo
from schemas import (
    ChatLog,
    ChatLogSummary,
    ConsentRequest,
    ConsentStatus,
    FavoriteSpotRequest,
    LocalFavoriteList,
    LocalFavoriteRequest,
    MyReview,
    ReviewInput,
    SavedChatRequest,
    SaveTripRequest,
    Spot,
    Trip,
)
from services.chat_logs import ChatLogNotFound, ConsentRequired, TooManyLogs, delete_log, get_log, list_logs, save_log
from services.consent import ConsentVersionMismatch, consent_status, record_consent, withdraw_consent
from services.photos import with_photo_address
from services.spot_favorites import FavoriteSpotNotFound, add_favorite_spot, list_favorite_spots, remove_favorite_spot
from services.local_favorites import LocalItemNotFound, add_favorite, list_favorites, remove_favorite

from services.account import AccountDeleteFailed, delete_account
from services.trips import EmptyTrip, TooManyTrips, TripNotFound, delete_trip, list_trips, save_trip
from services.reviews import ReviewNotFound, SpotNotFound, my_review, remove_review, write_review

router = APIRouter(tags=["내 정보"])

REVIEWS_SETUP_MESSAGE = "010_reviews.sql 을 아직 실행하지 않았어요. 잠시 뒤에 다시 시도해 주세요."


@router.get("/me/consent", response_model=ConsentStatus)
def get_my_consent(user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    return consent_status(repo, str(user.id))


@router.post("/me/consent", response_model=ConsentStatus)
def agree(body: ConsentRequest, user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        return record_consent(repo, str(user.id), body.version)
    except ConsentVersionMismatch:
        raise HTTPException(status_code=409, detail="동의서가 바뀌었어요. 화면을 새로 불러 다시 확인해 주세요.") from None


@router.delete("/me/consent", status_code=204)
def withdraw(user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    withdraw_consent(repo, str(user.id))
    return Response(status_code=204)


# ---------- 관광지 찜 ----------
@router.get("/me/favorites", response_model=list[Spot])
def my_spot_favorites(request: Request, user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    return [with_photo_address(s, request) for s in list_favorite_spots(repo, str(user.id))]


@router.post("/me/favorites", status_code=201, response_model=FavoriteSpotRequest)
def add_spot_favorite(body: FavoriteSpotRequest, user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        add_favorite_spot(repo, str(user.id), body.spot_id)
    except FavoriteSpotNotFound:
        raise HTTPException(status_code=404, detail="관광지를 찾을 수 없습니다.") from None
    return body


@router.delete("/me/favorites/{spot_id}", status_code=204)
def remove_spot_favorite(spot_id: int, user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    remove_favorite_spot(repo, str(user.id), spot_id)
    return Response(status_code=204)


# ---------- 술 · 특산품 찜 ----------
@router.get("/me/local-favorites", response_model=LocalFavoriteList)
def my_local_favorites(user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    return {"items": list_favorites(repo, str(user.id))}


@router.post("/me/local-favorites", status_code=201, response_model=LocalFavoriteRequest)
def add_local_favorite(
    body: LocalFavoriteRequest, user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)
):
    try:
        add_favorite(repo, str(user.id), body.type, body.id)
    except LocalItemNotFound:
        raise HTTPException(status_code=404, detail="없는 술 · 특산품이에요.") from None
    return body


@router.delete("/me/local-favorites/{item_type}/{item_id}", status_code=204)
def remove_local_favorite(
    item_type: Literal["drink", "product"],
    item_id: str,
    user: AuthenticatedUser = Depends(get_current_user),
    repo=Depends(get_repo),
):
    remove_favorite(repo, str(user.id), item_type, item_id)
    return Response(status_code=204)


# ---------- 관광지 후기 ----------
@router.get("/me/reviews/{spot_id}", response_model=MyReview)
def my_review_of(spot_id: int, user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        return my_review(repo, str(user.id), spot_id)
    except ReviewNotFound:
        raise HTTPException(status_code=404, detail="쓴 후기가 없어요.") from None


@router.put("/me/reviews/{spot_id}", response_model=MyReview)
def write_my_review(
    spot_id: int,
    body: ReviewInput,
    response: Response,
    user: AuthenticatedUser = Depends(get_current_user),
    repo=Depends(get_repo),
):
    try:
        review, created = write_review(repo, str(user.id), spot_id, body.rating, body.body)
    except SpotNotFound:
        raise HTTPException(status_code=404, detail="관광지를 찾을 수 없어요.") from None
    except ReviewsSetupMissing:
        raise HTTPException(status_code=503, detail=REVIEWS_SETUP_MESSAGE) from None
    response.status_code = 201 if created else 200
    return review


@router.delete("/me/reviews/{spot_id}", status_code=204)
def remove_my_review(spot_id: int, user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        remove_review(repo, str(user.id), spot_id)
    except ReviewsSetupMissing:
        raise HTTPException(status_code=503, detail=REVIEWS_SETUP_MESSAGE) from None
    return Response(status_code=204)


# ---------- 회원 탈퇴 ----------
@router.delete("/me", status_code=204)
def leave(user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        delete_account(repo, str(user.id))
    except AccountDeleteFailed:
        raise HTTPException(status_code=503, detail="탈퇴를 마치지 못했어요. 잠시 뒤에 다시 시도해 주세요.") from None
    return Response(status_code=204)


# ---------- 저장한 일정 ----------
@router.get("/me/trips", response_model=list[Trip])
def my_trips(user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    return list_trips(repo, str(user.id))


@router.post("/me/trips", status_code=201, response_model=Trip)
def save_my_trip(body: SaveTripRequest, user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        return save_trip(repo, str(user.id), body)
    except TooManyTrips:
        raise HTTPException(status_code=409, detail="일정은 50개까지 저장할 수 있어요. 지난 일정을 지운 뒤 저장해 주세요.") from None
    except EmptyTrip:
        raise HTTPException(status_code=422, detail="저장할 수 있는 장소가 없어요.") from None


@router.delete("/me/trips/{trip_id}", status_code=204)
def remove_my_trip(trip_id: int, user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        delete_trip(repo, str(user.id), trip_id)
    except TripNotFound:
        raise HTTPException(status_code=404, detail="저장한 일정을 찾을 수 없어요.") from None
    return Response(status_code=204)


# ---------- 저장한 상담 기록 ----------
@router.get("/me/chats", response_model=list[ChatLogSummary])
def my_chats(user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    return list_logs(repo, str(user.id))


@router.post("/me/chats", status_code=201, response_model=ChatLogSummary)
def save_chat(body: SavedChatRequest, user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        return save_log(repo, str(user.id), body)
    except ConsentRequired:
        raise HTTPException(status_code=403, detail="개인정보 수집·이용에 동의한 뒤 대화를 저장할 수 있어요.") from None
    except TooManyLogs:
        raise HTTPException(status_code=409, detail="대화는 50개까지 저장할 수 있어요. 지난 기록을 지운 뒤 저장해 주세요.") from None


@router.get("/me/chats/{log_id}", response_model=ChatLog)
def open_chat(log_id: int, user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        return get_log(repo, str(user.id), log_id)
    except ChatLogNotFound:
        raise HTTPException(status_code=404, detail="저장한 대화를 찾을 수 없어요.") from None


@router.delete("/me/chats/{log_id}", status_code=204)
def remove_chat(log_id: int, user: AuthenticatedUser = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        delete_log(repo, str(user.id), log_id)
    except ChatLogNotFound:
        raise HTTPException(status_code=404, detail="저장한 대화를 찾을 수 없어요.") from None
    return Response(status_code=204)
