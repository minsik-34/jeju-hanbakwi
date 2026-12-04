"""서버와 데이터 연결 상태를 확인하는 운영 주소."""

import logging

from fastapi import APIRouter, Depends

from config import settings
from repo import get_repo
from schemas import Status
from services.photos import count_photos

log = logging.getLogger("system")
router = APIRouter(tags=["운영"])


@router.get("/health")
def health():
    return {"status": "ok"}


@router.get("/status", response_model=Status)
def status(repo=Depends(get_repo)):
    try:
        _, count = repo.list_spots(page=1, size=1)
        database, spots = "ok", count
    except Exception as error:
        log.warning("DB 확인 실패: %s", error)
        database, spots = "error", None
    return {
        "database": database,
        "spots": spots,
        "ai": "ai" if settings.gemini_api_key else "rule",
        "login": "on" if settings.supabase_url and settings.supabase_service_role_key else "off",
        "photos": count_photos(),
    }
