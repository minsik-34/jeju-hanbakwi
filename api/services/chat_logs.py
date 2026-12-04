"""저장한 상담 기록 — 사용자가 "대화 저장"을 누를 때만 대화 글을 남깁니다.

저장은 지금 버전의 개인정보 동의가 있어야 합니다(동의서에 "저장한 상담 기록"이 들어 있음).
보기 · 지우기는 동의와 상관없이 본인 것만 할 수 있습니다. 동의를 철회하면 모두 지웁니다(services/consent.py).
"""

from schemas import SavedChatRequest
from services.consent import has_current_consent

MAX_LOGS_PER_USER = 50
_TITLE_LENGTH = 30


class ConsentRequired(Exception):
    """지금 버전에 동의하지 않았을 때."""


class TooManyLogs(Exception):
    """한 사람이 저장할 수 있는 개수를 넘었을 때."""


class ChatLogNotFound(Exception):
    """없거나 남의 기록일 때. 남의 것이 있는지도 알려 주지 않으려고 같은 오류를 씁니다."""


def make_title(body: SavedChatRequest) -> str:
    """첫 질문 앞부분을 제목으로 씁니다. 줄바꿈은 빈칸으로."""
    first = next((m.content for m in body.messages if m.role == "user"), body.messages[0].content)
    text = " ".join(first.split())
    return text if len(text) <= _TITLE_LENGTH else f"{text[:_TITLE_LENGTH]}…"


def save_log(repo, user_id: str, body: SavedChatRequest) -> dict:
    if not has_current_consent(repo, user_id):
        raise ConsentRequired
    if repo.count_chat_logs(user_id) >= MAX_LOGS_PER_USER:
        raise TooManyLogs
    messages = [{"role": m.role, "content": m.content} for m in body.messages]
    return repo.add_chat_log(user_id, make_title(body), messages)


def list_logs(repo, user_id: str) -> list[dict]:
    return repo.list_chat_logs(user_id)


def get_log(repo, user_id: str, log_id: int) -> dict:
    row = repo.get_chat_log(user_id, log_id)
    if row is None:
        raise ChatLogNotFound
    return row


def delete_log(repo, user_id: str, log_id: int) -> None:
    if not repo.delete_chat_log(user_id, log_id):
        raise ChatLogNotFound
