"""Supabase 액세스 토큰을 확인해 신뢰할 수 있는 사용자 ID 를 얻습니다."""

from dataclasses import dataclass
from uuid import UUID

import httpx
from fastapi import Depends, Header, HTTPException

from config import settings
from repo import get_repo


@dataclass(frozen=True)
class AuthenticatedUser:
    id: UUID
    email: str = ""
    # 구글로 로그인했고 이메일 인증이 끝난 계정인가. 관리자 확인에만 씁니다(기본은 False — 모르면 믿지 않음).
    verified_google: bool = False


def get_current_user(authorization: str | None = Header(default=None), repo=Depends(get_repo)) -> AuthenticatedUser:
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Google 로그인 후 이용해 주세요.")
    if not settings.supabase_url or not settings.supabase_service_role_key:
        raise HTTPException(status_code=503, detail="로그인 확인 설정이 되어 있지 않습니다.")

    try:
        response = httpx.get(
            f"{settings.supabase_url}/auth/v1/user",
            headers={
                "apikey": settings.supabase_service_role_key,
                "Authorization": authorization,
            },
            timeout=8,
        )
    except httpx.HTTPError as error:
        raise HTTPException(status_code=503, detail="로그인 확인 서버에 연결할 수 없습니다.") from error

    if response.status_code in (401, 403):
        raise HTTPException(status_code=401, detail="로그인 정보가 만료되었습니다. 다시 로그인해 주세요.")
    if response.status_code != 200:
        raise HTTPException(status_code=503, detail="로그인 확인 서버에서 오류가 발생했습니다.")

    try:
        user_id = UUID(response.json()["id"])
    except (ValueError, KeyError, TypeError):
        raise HTTPException(status_code=401, detail="로그인 정보를 확인할 수 없습니다.") from None
    email = response.json().get("email")
    if repo.is_suspended(str(user_id)):
        raise HTTPException(status_code=403, detail="이용이 정지된 계정입니다. 문의해 주세요.")
    body = response.json()
    app_metadata = body.get("app_metadata") if isinstance(body.get("app_metadata"), dict) else {}
    # 이메일/비밀번호로 가입한 사람이 관리자 이메일을 흉내 내지 못하도록, 인증된 구글 계정인지 함께 봅니다.
    verified_google = bool(body.get("email_confirmed_at")) and app_metadata.get("provider") == "google"
    return AuthenticatedUser(
        id=user_id, email=email.lower() if isinstance(email, str) else "", verified_google=verified_google
    )


def get_admin_user(user: AuthenticatedUser = Depends(get_current_user)) -> AuthenticatedUser:
    """관리자만 통과. 로그인 확인(401)을 먼저 하고, 관리자 목록에 없으면 403 입니다."""
    if not user.email or user.email not in settings.admin_emails or not user.verified_google:
        raise HTTPException(status_code=403, detail="관리자만 사용할 수 있습니다.")
    return user
