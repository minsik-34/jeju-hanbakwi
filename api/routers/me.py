"""로그인한 사용자 본인의 주소. 받은 요청을 서비스에 넘기고 결과를 돌려주기만 합니다.

사용자 ID 는 요청 본문이 아니라 로그인 토큰(get_current_user)에서만 꺼냅니다.
"""

from fastapi import APIRouter, Depends, HTTPException, Response

from auth import AuthenticatedUser, get_current_user
from repo import get_repo
from schemas import ConsentRequest, ConsentStatus
from services.consent import ConsentVersionMismatch, consent_status, record_consent, withdraw_consent

router = APIRouter(tags=["내 정보"])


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
