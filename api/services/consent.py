"""개인정보 수집 · 이용 동의 — 지금 버전에 동의했는지 판단합니다.

동의서(docs/privacy-consent.md)가 바뀌면 constants.CONSENT_VERSION 을 올립니다.
버전이 다른 옛 동의는 "동의 안 함"으로 봅니다. 그래야 바뀐 내용에 다시 동의를 받습니다.
"""

from constants import CONSENT_VERSION
from schemas import ConsentStatus


class ConsentVersionMismatch(Exception):
    """화면이 보여 준 동의서가 지금 버전과 다를 때."""


def consent_status(repo, user_id: str) -> ConsentStatus:
    row = repo.get_consent(user_id)
    if row and row.get("version") == CONSENT_VERSION:
        return ConsentStatus(version=CONSENT_VERSION, agreed=True, agreed_at=row.get("agreed_at"))
    return ConsentStatus(version=CONSENT_VERSION, agreed=False)


def has_current_consent(repo, user_id: str) -> bool:
    return consent_status(repo, user_id).agreed


def record_consent(repo, user_id: str, version: str) -> ConsentStatus:
    if version != CONSENT_VERSION:
        raise ConsentVersionMismatch
    row = repo.save_consent(user_id, version)
    return ConsentStatus(version=CONSENT_VERSION, agreed=True, agreed_at=row.get("agreed_at"))


def withdraw_consent(repo, user_id: str) -> None:
    # 저장한 상담 기록은 동의를 근거로 모은 것이라 철회하면 함께 지웁니다(동의서 · 처리방침에 적음).
    repo.delete_all_chat_logs(user_id)
    repo.delete_consent(user_id)
