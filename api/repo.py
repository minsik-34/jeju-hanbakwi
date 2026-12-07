"""DB(Supabase)에 묻고 답을 받아 오는 곳. (저장소 패턴)

서버의 다른 파일은 DB 를 직접 만지지 않고 여기 있는 함수만 부릅니다.
=> DB 가 바뀌어도 이 파일만 고치면 되고, 테스트에서는 가짜(tests/fakes.py)로 바꿔 끼울 수 있습니다.

다른 파일이 기대하는 함수는 아래가 전부입니다. 가짜 DB 도 이 이름과 모양만 맞추면 됩니다.
  list_spots(page, size) → (목록, 전체 개수) · list_all_spots() → 전부(id 순서)
  get_spot(spot_id) → 한 곳 또는 None
  list_local_flowers() · list_local_drinks() · list_local_products() · list_local_breweries() → 목록
  get_consent(user_id) → {version, agreed_at} 또는 None · save_consent(user_id, version) → 저장한 줄 · delete_consent(user_id)
"""

from datetime import datetime, timezone
from functools import lru_cache

from supabase import Client, create_client

from config import settings


@lru_cache
def get_client() -> Client:
    """Supabase 연결은 한 번만 만들어 계속 씁니다."""
    if not settings.supabase_url or not settings.supabase_service_role_key:
        raise RuntimeError("api/.env 에 SUPABASE_URL 과 SUPABASE_SERVICE_ROLE_KEY 를 넣어 주세요.")
    return create_client(settings.supabase_url, settings.supabase_service_role_key)


class SupabaseRepo:
    def __init__(self, client: Client):
        self.db = client

    # ---------- 관광지 ----------
    def list_spots(self, page=1, size=20):
        """관광지를 id 순서로 쪽을 나눠 돌려줍니다. → (목록, 전체 개수)"""
        query = self.db.table("spots").select("*", count="exact")
        start = (page - 1) * size
        result = query.order("id").range(start, start + size - 1).execute()
        return result.data, result.count or 0

    def list_all_spots(self):
        """관광지 전부를 id 순서로. 목록 거르기 · 정렬은 services/spots.py 가 합니다.

        Supabase 는 한 번에 1000줄까지만 주므로, 더 있으면 1000줄씩 이어 받습니다.
        """
        rows: list[dict] = []
        while True:
            chunk = self.db.table("spots").select("*").order("id").range(len(rows), len(rows) + 999).execute().data
            rows.extend(chunk)
            if len(chunk) < 1000:
                return rows

    def get_spot(self, spot_id: int):
        result = self.db.table("spots").select("*").eq("id", spot_id).limit(1).execute()
        return result.data[0] if result.data else None

    def upsert_spots(self, rows: list[dict]) -> int:
        """원본 출처·번호가 같은 관광지는 갱신하고, 새 관광지는 추가합니다."""
        if not rows:
            return 0
        self.db.table("spots").upsert(rows, on_conflict="source,source_id").execute()
        return len(rows)

    # ---------- 내 주제: 제주 술 · 특산품 ----------
    # 몇십 줄뿐이라 통째로 읽고, 달 · 술 이름으로 거르는 일은 services/local_topic.py 가 합니다.
    def _list_by_order(self, table: str):
        return self.db.table(table).select("*").order("sort_order").execute().data

    def list_local_flowers(self):
        return self._list_by_order("local_flowers")

    def list_local_drinks(self):
        return self._list_by_order("local_drinks")

    def list_local_products(self):
        return self._list_by_order("local_products")

    def list_local_breweries(self):
        return self._list_by_order("local_breweries")

    # ---------- 개인정보 동의 ----------
    # user_consents 는 사용자마다 한 줄. 항상 user_id 조건을 붙입니다(서버는 RLS 를 건너뜀).
    def get_consent(self, user_id: str):
        result = (
            self.db.table("user_consents").select("version, agreed_at").eq("user_id", user_id).limit(1).execute()
        )
        return result.data[0] if result.data else None

    def save_consent(self, user_id: str, version: str):
        # 다시 동의하면 시각도 새로 적어야 해서 값을 직접 넣습니다(기본값은 처음 넣을 때만 쓰임).
        row = {"user_id": user_id, "version": version, "agreed_at": datetime.now(timezone.utc).isoformat()}
        result = self.db.table("user_consents").upsert(row, on_conflict="user_id").execute()
        return result.data[0]

    def delete_consent(self, user_id: str) -> None:
        self.db.table("user_consents").delete().eq("user_id", user_id).execute()

    # ---------- 술 · 특산품 찜 ----------
    # local_favorites 도 항상 user_id 조건을 붙입니다(서버는 RLS 를 건너뜀).
    def list_local_favorites(self, user_id: str):
        result = (
            self.db.table("local_favorites")
            .select("item_type, item_id, created_at")
            .eq("user_id", user_id)
            .order("created_at", desc=True)
            .execute()
        )
        return result.data

    def add_local_favorite(self, user_id: str, item_type: str, item_id: str) -> None:
        # 이미 찜했으면 그대로 둡니다(두 번 눌러도 오류 없이).
        row = {"user_id": user_id, "item_type": item_type, "item_id": item_id}
        self.db.table("local_favorites").upsert(
            row, on_conflict="user_id,item_type,item_id", ignore_duplicates=True
        ).execute()

    def delete_local_favorite(self, user_id: str, item_type: str, item_id: str) -> None:
        (
            self.db.table("local_favorites")
            .delete()
            .eq("user_id", user_id)
            .eq("item_type", item_type)
            .eq("item_id", item_id)
            .execute()
        )

    # ---------- 저장한 상담 기록 ----------
    # chat_logs 도 항상 user_id 조건을 붙입니다. 남의 id 를 넣어도 내 것만 찾습니다.
    def list_chat_logs(self, user_id: str):
        result = (
            self.db.table("chat_logs")
            .select("id, title, created_at")
            .eq("user_id", user_id)
            .order("created_at", desc=True)
            .execute()
        )
        return result.data

    def count_chat_logs(self, user_id: str) -> int:
        result = self.db.table("chat_logs").select("id", count="exact").eq("user_id", user_id).limit(1).execute()
        return result.count or 0

    def get_chat_log(self, user_id: str, log_id: int):
        result = (
            self.db.table("chat_logs")
            .select("id, title, messages, created_at")
            .eq("user_id", user_id)
            .eq("id", log_id)
            .limit(1)
            .execute()
        )
        return result.data[0] if result.data else None

    def add_chat_log(self, user_id: str, title: str, messages: list[dict]):
        row = {"user_id": user_id, "title": title, "messages": messages}
        result = self.db.table("chat_logs").insert(row).execute()
        saved = result.data[0]
        return {"id": saved["id"], "title": saved["title"], "created_at": saved["created_at"]}

    def delete_chat_log(self, user_id: str, log_id: int) -> bool:
        """지운 줄이 있으면 True (없거나 남의 것이면 False)."""
        result = self.db.table("chat_logs").delete().eq("user_id", user_id).eq("id", log_id).execute()
        return bool(result.data)

    def delete_all_chat_logs(self, user_id: str) -> None:
        self.db.table("chat_logs").delete().eq("user_id", user_id).execute()

    def reserve_chat_request(self, user_id: str) -> tuple[bool, int, bool]:
        """분당 요청 수를 제한하고, 남은 무료 상담 횟수와 이번 요청이 무료였는지를 원자적으로 계산합니다."""
        result = self.db.rpc("reserve_chat_request", {"p_user_id": user_id}).execute()
        rows = result.data
        if not isinstance(rows, list) or len(rows) != 1:
            raise RuntimeError("reserve_chat_request 응답 모양이 올바르지 않습니다.")
        row = rows[0]
        if not isinstance(row, dict) or type(row.get("allowed")) is not bool:
            raise RuntimeError("reserve_chat_request 응답 모양이 올바르지 않습니다.")
        remaining = row.get("free_remaining")
        if type(remaining) is not int or not 0 <= remaining <= 3:
            raise RuntimeError("reserve_chat_request 응답 모양이 올바르지 않습니다.")
        if type(row.get("used_free")) is not bool:
            raise RuntimeError("reserve_chat_request 응답 모양이 올바르지 않습니다.")
        return row["allowed"], remaining, row["used_free"]


def get_repo() -> SupabaseRepo:
    return SupabaseRepo(get_client())
