"""회원 탈퇴. 사용자 ID 는 늘 로그인 토큰에서 꺼낸 값만 받습니다(routers/me.py).

표마다 내 자료를 먼저 지우고, 마지막에 로그인 계정을 지웁니다.
순서를 이렇게 둔 까닭: 계정 지우기가 실패해도 자료는 남지 않고, 다시 시도하면 계정만 지우면 됩니다.
"""

import logging

logger = logging.getLogger(__name__)


class AccountDeleteFailed(Exception):
    """로그인 계정을 지우지 못했을 때(Supabase 인증 서버 오류 등)."""


def delete_account(repo, user_id: str) -> None:
    repo.delete_user_data(user_id)
    try:
        repo.delete_auth_user(user_id)
    except Exception as error:  # 인증 서버 오류의 종류가 여러 가지라 모두 같은 503 으로 알립니다.
        logger.warning("회원 탈퇴: 계정 지우기 실패 (%s)", type(error).__name__)
        raise AccountDeleteFailed from error
