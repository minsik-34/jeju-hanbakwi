"""DB(Supabase)에 묻고 답을 받아 오는 곳. (저장소 패턴)

서버의 다른 파일은 DB 를 직접 만지지 않고 여기 있는 함수만 부릅니다.
=> DB 가 바뀌어도 이 파일만 고치면 되고, 테스트에서는 가짜(tests/fakes.py)로 바꿔 끼울 수 있습니다.

다른 파일이 기대하는 함수는 아래가 전부입니다. 가짜 DB 도 이 이름과 모양만 맞추면 됩니다.
  list_spots(page, size) → (목록, 전체 개수) · list_all_spots() → 전부(id 순서)
  get_spot(spot_id) → 한 곳 또는 None
  list_local_flowers() · list_local_drinks() · list_local_products() · list_local_breweries() → 목록
  관리자: admin_list(table) · admin_get(table, id) · admin_insert(table, row) · admin_update(table, id, patch)
          list_auth_users() · list_suspensions() · is_suspended(user_id) · set_suspension(user_id, reason) · clear_suspension(user_id)
  (숨긴 항목은 공개용 함수에서 빠집니다. 숨기기 칸이 아직 없어도 동작하도록 파이썬에서 거릅니다.)
  후기: list_reviews(spot_id) · get_review(user_id, spot_id) · save_review(user_id, spot_id, rating, body) → (줄, 새로 만들었는지)
        delete_review(user_id, spot_id) · set_review_hidden(review_id, hidden) → 줄 또는 None · admin_list_reviews() → 모든 후기
  get_consent(user_id) → {version, agreed_at} 또는 None · save_consent(user_id, version) → 저장한 줄 · delete_consent(user_id)
"""

from datetime import datetime, timezone
from functools import lru_cache

from postgrest.exceptions import APIError
from supabase import Client, create_client

from config import settings


class AdminSetupMissing(Exception):
    """009_admin.sql 을 아직 실행하지 않아 숨기기 · 정지 칸이 없을 때."""


class ReviewsSetupMissing(Exception):
    """010_reviews.sql 을 아직 실행하지 않아 후기 표가 없을 때."""


def _visible(rows: list[dict]) -> list[dict]:
    return [row for row in rows if not row.get("hidden")]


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
                return _visible(rows)

    def get_spot(self, spot_id: int):
        result = self.db.table("spots").select("*").eq("id", spot_id).limit(1).execute()
        row = result.data[0] if result.data else None
        return None if row is None or row.get("hidden") else row

    def upsert_spots(self, rows: list[dict]) -> int:
        """원본 출처·번호가 같은 관광지는 갱신하고, 새 관광지는 추가합니다."""
        if not rows:
            return 0
        self.db.table("spots").upsert(rows, on_conflict="source,source_id").execute()
        return len(rows)

    # ---------- 내 주제: 제주 술 · 특산품 ----------
    # 몇십 줄뿐이라 통째로 읽고, 달 · 술 이름으로 거르는 일은 services/local_topic.py 가 합니다.
    def _list_by_order(self, table: str):
        return _visible(self.db.table(table).select("*").order("sort_order").execute().data)

    def list_local_flowers(self):
        return self._list_by_order("local_flowers")

    def list_local_drinks(self):
        return self._list_by_order("local_drinks")

    def list_local_products(self):
        return self._list_by_order("local_products")

    def list_local_breweries(self):
        return self._list_by_order("local_breweries")

    # ---------- 관리자 ----------
    # 숨긴 것까지 모두 다룹니다. 관리자 확인은 routers/admin.py 의 get_admin_user 가 합니다.
    def admin_list(self, table: str):
        order = "id" if table == "spots" else "sort_order"
        rows: list[dict] = []
        while True:
            chunk = self.db.table(table).select("*").order(order).range(len(rows), len(rows) + 999).execute().data
            rows.extend(chunk)
            if len(chunk) < 1000:
                return rows

    def admin_get(self, table: str, item_id):
        result = self.db.table(table).select("*").eq("id", item_id).limit(1).execute()
        return result.data[0] if result.data else None

    def admin_insert(self, table: str, row: dict):
        return self._admin_write(lambda: self.db.table(table).insert(row).execute())[0]

    def admin_update(self, table: str, item_id, patch: dict):
        data = self._admin_write(lambda: self.db.table(table).update(patch).eq("id", item_id).execute())
        return data[0] if data else None

    @staticmethod
    def _admin_write(run):
        try:
            return run().data
        except APIError as error:
            if error.code in ("PGRST204", "42703", "42P01", "PGRST205"):  # 칸 · 표가 없음
                raise AdminSetupMissing from error
            raise

    def list_auth_users(self):
        """가입한 사용자 전부(Supabase 인증). 비밀 키로만 부를 수 있습니다."""
        users, page = [], 1
        while True:
            chunk = self.db.auth.admin.list_users(page=page, per_page=1000)
            users.extend(chunk)
            if len(chunk) < 1000:
                break
            page += 1
        return [
            {
                "id": str(u.id),
                "email": u.email or "",
                "created_at": u.created_at.isoformat() if u.created_at else "",
                "last_sign_in_at": u.last_sign_in_at.isoformat() if u.last_sign_in_at else None,
            }
            for u in users
        ]

    def list_suspensions(self):
        try:
            rows = self.db.table("user_suspensions").select("user_id, reason").execute().data
        except APIError as error:
            raise AdminSetupMissing from error
        return {row["user_id"]: row["reason"] for row in rows}

    def is_suspended(self, user_id: str) -> bool:
        try:
            result = self.db.table("user_suspensions").select("user_id").eq("user_id", user_id).limit(1).execute()
        except APIError:
            return False  # 009 를 실행하기 전에는 정지된 사람이 없습니다
        return bool(result.data)

    def set_suspension(self, user_id: str, reason: str) -> None:
        row = {"user_id": user_id, "reason": reason}
        self._admin_write(lambda: self.db.table("user_suspensions").upsert(row, on_conflict="user_id").execute())

    def clear_suspension(self, user_id: str) -> None:
        self._admin_write(lambda: self.db.table("user_suspensions").delete().eq("user_id", user_id).execute())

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

    # ---------- 관광지 찜 ----------
    # favorites 도 항상 user_id 조건을 붙입니다(서버는 RLS 를 건너뜀).
    def list_favorite_spot_ids(self, user_id: str) -> list[int]:
        """최근에 찜한 순의 관광지 id."""
        rows = (
            self.db.table("favorites")
            .select("spot_id")
            .eq("user_id", user_id)
            .order("created_at", desc=True)
            .execute()
            .data
        )
        return [r["spot_id"] for r in rows]

    def add_favorite_spot(self, user_id: str, spot_id: int) -> None:
        # 이미 찜했으면 그대로 둡니다(두 번 눌러도 오류 없이).
        self.db.table("favorites").upsert(
            {"user_id": user_id, "spot_id": spot_id}, on_conflict="user_id,spot_id", ignore_duplicates=True
        ).execute()

    def delete_favorite_spot(self, user_id: str, spot_id: int) -> None:
        self.db.table("favorites").delete().eq("user_id", user_id).eq("spot_id", spot_id).execute()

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

    # ---------- 관광지 후기 ----------
    # spot_reviews 는 사용자 글이라 쓰기 · 지우기에는 항상 user_id 조건을 붙입니다(서버는 RLS 를 건너뜀).
    # 010_reviews.sql 을 실행하기 전에는 목록은 비어 있고, 쓰기는 ReviewsSetupMissing 입니다.
    def list_reviews(self, spot_id: int):
        """숨기지 않은 후기를 최신(id 큰 것)부터. 한 관광지의 후기는 많지 않아 한 번에 받습니다."""
        try:
            rows = (
                self.db.table("spot_reviews")
                .select("id, user_id, rating, body, created_at")
                .eq("spot_id", spot_id)
                .eq("hidden", False)
                .order("id", desc=True)
                .execute()
                .data
            )
        except APIError:
            return []
        return rows

    def admin_list_reviews(self):
        """관리자용: 숨긴 것까지 모든 후기(id 순서). 010 전에는 빈 목록."""
        rows: list[dict] = []
        try:
            while True:
                chunk = self.db.table("spot_reviews").select("*").order("id").range(len(rows), len(rows) + 999).execute().data
                rows.extend(chunk)
                if len(chunk) < 1000:
                    return rows
        except APIError:
            return []

    def get_review(self, user_id: str, spot_id: int):
        try:
            result = (
                self.db.table("spot_reviews")
                .select("id, user_id, rating, body, hidden, created_at")
                .eq("user_id", user_id)
                .eq("spot_id", spot_id)
                .limit(1)
                .execute()
            )
        except APIError:
            return None
        return result.data[0] if result.data else None

    def save_review(self, user_id: str, spot_id: int, rating: int, body: str):
        """없으면 만들고 있으면 고칩니다. hidden 은 건드리지 않습니다(숨긴 글은 고쳐도 숨김). → (줄, 새로 만들었는지)"""
        existing = self.get_review(user_id, spot_id)
        now = datetime.now(timezone.utc).isoformat()
        if existing:
            patch = {"rating": rating, "body": body, "updated_at": now}
            data = self._review_write(
                lambda: self.db.table("spot_reviews").update(patch).eq("id", existing["id"]).eq("user_id", user_id).execute()
            )
            return data[0], False
        row = {"user_id": user_id, "spot_id": spot_id, "rating": rating, "body": body}
        data = self._review_write(lambda: self.db.table("spot_reviews").insert(row).execute())
        return data[0], True

    def delete_review(self, user_id: str, spot_id: int) -> None:
        self._review_write(
            lambda: self.db.table("spot_reviews").delete().eq("user_id", user_id).eq("spot_id", spot_id).execute()
        )

    def set_review_hidden(self, review_id: int, hidden: bool):
        """관리자용. → 바뀐 줄 또는 None(없는 후기)"""
        data = self._review_write(
            lambda: self.db.table("spot_reviews").update({"hidden": hidden}).eq("id", review_id).execute()
        )
        return data[0] if data else None

    @staticmethod
    def _review_write(run):
        try:
            return run().data
        except APIError as error:
            if error.code in ("PGRST204", "42703", "42P01", "PGRST205"):  # 표가 없음
                raise ReviewsSetupMissing from error
            raise

    # ---------- 회원 탈퇴 ----------
    # 사용자 자료가 있는 표들. 새 표를 만들면 여기에도 더합니다(빠지면 탈퇴해도 자료가 남음).
    USER_TABLES = (
        "favorites",
        "local_favorites",
        "trips",
        "chat_logs",
        "spot_reviews",
        "user_consents",
        "chat_usage",
        "user_suspensions",
    )

    def delete_user_data(self, user_id: str) -> None:
        """표마다 이 사용자 줄을 지웁니다. 아직 만들지 않은 표(마이그레이션 전)는 건너뜁니다."""
        for table in self.USER_TABLES:
            try:
                self.db.table(table).delete().eq("user_id", user_id).execute()
            except APIError as error:
                if error.code not in ("42P01", "PGRST205"):  # 표가 없음
                    raise

    def delete_auth_user(self, user_id: str) -> None:
        """Supabase 로그인 계정을 지웁니다(비밀 키로만 가능)."""
        self.db.auth.admin.delete_user(user_id)

    # ---------- 저장한 일정 ----------
    # trips 도 항상 user_id 조건을 붙입니다(서버는 비밀 키로 RLS 를 건너뜀). 남의 id 를 넣어도 내 것만.
    def list_trips(self, user_id: str):
        result = (
            self.db.table("trips")
            .select("id, title, itinerary, created_at")
            .eq("user_id", user_id)
            .order("created_at", desc=True)
            .execute()
        )
        return result.data

    def count_trips(self, user_id: str) -> int:
        result = self.db.table("trips").select("id", count="exact").eq("user_id", user_id).limit(1).execute()
        return result.count or 0

    def add_trip(self, user_id: str, title: str, itinerary: list[dict]):
        row = {"user_id": user_id, "title": title, "itinerary": itinerary}
        saved = self.db.table("trips").insert(row).execute().data[0]
        return {k: saved[k] for k in ("id", "title", "itinerary", "created_at")}

    def delete_trip(self, user_id: str, trip_id: int) -> bool:
        """지운 줄이 있으면 True (없거나 남의 것이면 False)."""
        result = self.db.table("trips").delete().eq("user_id", user_id).eq("id", trip_id).execute()
        return bool(result.data)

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
