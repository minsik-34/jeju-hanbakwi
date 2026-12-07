"""AI 일정 주소. 요청을 서비스에 전달하고 결과를 돌려줍니다."""

from fastapi import APIRouter, Depends, Header, HTTPException, Request

from auth import AuthenticatedUser, get_current_user
from config import settings
from repo import get_repo
from schemas import ChatRequest, ChatResponse, PlanRequest, PlanResponse, Spot
from services.chat import GeminiChatError, reply_to_chat
from services.consent import has_current_consent
from services.photos import with_photo_addresses
from services.planner import NoSpotsToPlan, plan_trip
from services.rate_limit import allow_plan_request, client_ip

router = APIRouter(tags=["일정"])


@router.post("/agent/plan", response_model=PlanResponse)
def create_plan(body: PlanRequest, request: Request, repo=Depends(get_repo)):
    if not allow_plan_request(client_ip(request.headers, request.client.host if request.client else None)):
        raise HTTPException(status_code=429, detail="AI 일정 요청이 너무 많아요. 잠시 후 다시 시도해 주세요.")
    try:
        result = plan_trip(body, repo, settings.gemini_api_key)
    except NoSpotsToPlan:
        raise HTTPException(status_code=404, detail="고른 관광지를 찾을 수 없어요.") from None
    response = result.model_dump()
    response["sources"] = with_photo_addresses(
        [spot.model_dump() for spot in result.sources],
        request,
    )
    return response


@router.post("/agent/chat", response_model=ChatResponse)
def create_chat_reply(
    body: ChatRequest,
    personal_api_key: str | None = Header(default=None, alias="X-Gemini-Api-Key"),
    repo=Depends(get_repo),
    user: AuthenticatedUser = Depends(get_current_user),
):
    if personal_api_key is not None and len(personal_api_key) > 256:
        raise HTTPException(status_code=422, detail="개인 Gemini 키가 너무 깁니다.")
    # 동의 전에는 횟수도 세지 않고 막습니다. 화면을 건너뛰어도 동의 없이는 상담할 수 없게.
    if not has_current_consent(repo, str(user.id)):
        raise HTTPException(status_code=403, detail="개인정보 수집·이용에 동의한 뒤 상담을 이용할 수 있어요.")
    allowed, free_remaining, used_free = repo.reserve_chat_request(str(user.id))
    if not allowed:
        raise HTTPException(status_code=429, detail="잠시 후 다시 이용해 주세요. 분당 상담 횟수를 초과했습니다.")

    # 남은 횟수가 0 이어도 방금 마지막 무료(3번째)를 쓴 요청이면 서버 키로 답합니다.
    used_personal_key = not used_free
    api_key = personal_api_key if used_personal_key else settings.gemini_api_key
    if not api_key:
        if used_personal_key:
            raise HTTPException(status_code=402, detail="무료 상담 3회를 모두 사용했습니다. 개인 Gemini 키를 입력해 주세요.")
        raise HTTPException(status_code=503, detail="AI 상담을 사용할 수 없어요. 서버의 Gemini 설정을 확인해 주세요.")

    try:
        result = reply_to_chat(body, repo, api_key)
    except GeminiChatError as error:
        raise HTTPException(
            status_code=503,
            detail="AI 상담을 사용할 수 없어요. Gemini 키와 연결을 확인해 주세요.",
        ) from error
    return ChatResponse(
        answer=result.answer,
        free_remaining=free_remaining,
        used_personal_key=used_personal_key,
    )
