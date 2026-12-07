"""테스트용 가짜 DB. repo.SupabaseRepo 와 같은 함수를 메모리 안에서 흉내 냅니다."""


def make_spot(spot_id: int, title: str, category: str, area: str, theme_tags: list[str], indoor: bool) -> dict:
    """필드는 schemas.Spot 과 같습니다."""
    return {
        "id": spot_id,
        "title": title,
        "category": category,
        "area": area,
        "address": f"제주특별자치도 {title}",
        "lat": 33.4,
        "lng": 126.5,
        "image_url": None,
        "image_credit": None,
        "image_source_url": None,
        "overview": f"{title} 소개 글입니다.",
        "one_liner": f"{title} 한 줄 소개입니다.",
        "theme_tags": theme_tags,
        "indoor": indoor,
    }


# 테스트 안에 직접 적은 관광지 12건
SPOTS = [
    make_spot(1, "성산일출봉", "관광지", "동부", ["바다", "오름", "사진"], False),
    make_spot(2, "만장굴", "관광지", "동부", [], True),
    make_spot(3, "협재해수욕장", "관광지", "서부", ["바다", "아이와"], False),
    make_spot(4, "천지연폭포", "관광지", "서귀포시", ["숲", "폭포"], False),
    make_spot(5, "오설록 티뮤지엄", "문화시설", "서부", ["박물관", "카페", "술·특산품"], True),
    make_spot(6, "아쿠아플라넷 제주", "문화시설", "동부", ["아이와"], True),
    make_spot(7, "국립제주박물관", "문화시설", "제주시", ["박물관", "체험", "역사", "아이와"], True),
    make_spot(8, "사려니숲길", "관광지", "동부", ["숲"], False),
    make_spot(9, "새별오름", "관광지", "서부", ["오름"], False),
    make_spot(10, "카멜리아힐", "관광지", "서부", ["사진"], False),
    make_spot(11, "동문재래시장", "쇼핑", "제주시", ["시장", "술·특산품"], False),
    make_spot(12, "흑돼지거리", "음식점", "제주시", ["술·특산품"], False),
]


# 내 주제(제주 술 · 특산품) — 거르기를 확인할 만큼만 적었습니다. 필드는 schemas 의 Flower · Drink · Product · Brewery 와 같습니다.
FLOWERS = [
    {"id": "camellia", "name": "동백", "months": [12, 1, 2, 3], "story": "겨울 꽃"},
    {"id": "canola", "name": "유채", "months": [3, 4], "story": "봄 꽃"},
]

DRINKS = [
    {"id": "omegi", "name": "오메기술", "kind": "맑은 술(약주)", "strength": "13~16도", "story": "차조 술", "taste": "은은한 단맛", "pairing": ["빙떡"]},
    {"id": "gosori", "name": "고소리술", "kind": "증류식 소주", "strength": "40도", "story": "내린 술", "taste": "진한 곡물 향", "pairing": ["돔베고기"]},
]

PRODUCTS = [
    {"id": "tangerine", "name": "노지 감귤", "kind": "과일", "area": "서귀포", "months": [10, 11, 12, 1], "note": "겨울 과일",
     "image_url": "https://example.org/tangerine.jpg", "image_credit": "Wikimedia Commons · CC0",
     "image_source_url": "https://commons.wikimedia.org/wiki/File:Tangerine.jpg"},
    {"id": "gosari", "name": "고사리", "kind": "나물", "area": "중산간", "months": [4, 5], "note": "봄 나물"},
    {"id": "blackpork", "name": "흑돼지", "kind": "축산물", "area": "제주 전역", "months": list(range(1, 13)), "note": "연중"},
]

BREWERIES = [
    {"id": "a", "name": "가 양조장", "area": "제주시", "town": "애월읍", "lat": 33.4, "lng": 126.3, "drinks": ["오메기술", "고소리술"], "note": ""},
    {"id": "b", "name": "나 양조장", "area": "서귀포시", "town": "남원읍", "lat": 33.2, "lng": 126.6, "drinks": ["감귤 와인"], "note": ""},
]


class FakeRepo:
    def __init__(self):
        self.spots = [dict(spot) for spot in SPOTS]
        self.chat_free_used = 0
        self.chat_request_count = 0
        self.chat_minute_limit = 10
        self.consents = {}  # user_id → {version, agreed_at}
        self.chat_logs = []  # {id, user_id, title, messages, created_at}
        self.trips = []  # {id, user_id, title, itinerary, created_at}
        self.deleted_users = []  # 회원 탈퇴로 자료를 지운 사용자
        self.deleted_auth_users = []  # 로그인 계정까지 지운 사용자
        self.fail_auth_delete = False
        self.reviews = []  # {id, spot_id, user_id, rating, body, hidden, created_at}
        self.reviews_ready = True  # False 면 010_reviews.sql 을 실행하기 전 상태를 흉내
        self.favorite_spots = []  # {user_id, spot_id} — 뒤가 최근
        self.local_favorites = []  # {user_id, item_type, item_id, created_at} — 뒤가 최근
        # 관리자: 표 이름 → 줄들(숨긴 것 포함), 가입한 사용자, 정지(user_id → 이유)
        self.tables = {
            "spots": self.spots,
            "local_drinks": [dict(x, sort_order=i) for i, x in enumerate(DRINKS, 1)],
            "local_products": [dict(x, sort_order=i) for i, x in enumerate(PRODUCTS, 1)],
            "local_breweries": [dict(x, sort_order=i) for i, x in enumerate(BREWERIES, 1)],
        }
        self.auth_users = [
            {"id": "11111111-1111-4111-8111-111111111111", "email": "a@example.com", "created_at": "2026-01-01T00:00:00+00:00", "last_sign_in_at": None},
            {"id": "22222222-2222-4222-8222-222222222222", "email": "b@example.com", "created_at": "2026-02-01T00:00:00+00:00", "last_sign_in_at": None},
        ]
        self.suspensions = {}

    def list_spots(self, page=1, size=20):
        start = (page - 1) * size
        return self.spots[start : start + size], len(self.spots)

    def list_all_spots(self):
        return [dict(s) for s in self.spots if not s.get("hidden")]

    def get_spot(self, spot_id):
        return next((s for s in self.spots if s["id"] == spot_id and not s.get("hidden")), None)

    def _shown(self, table):
        return [dict(x) for x in self.tables[table] if not x.get("hidden")]

    def list_local_flowers(self):
        return [dict(x) for x in FLOWERS]

    def list_local_drinks(self):
        return self._shown("local_drinks")

    def list_local_products(self):
        return self._shown("local_products")

    def list_local_breweries(self):
        return self._shown("local_breweries")

    def admin_list(self, table):
        return [dict(x) for x in self.tables[table]]

    def admin_get(self, table, item_id):
        return next((dict(x) for x in self.tables[table] if x["id"] == item_id), None)

    def admin_insert(self, table, row):
        self.tables[table].append(dict(row))
        return dict(row)

    def admin_update(self, table, item_id, patch):
        for row in self.tables[table]:
            if row["id"] == item_id:
                row.update(patch)
                return dict(row)
        return None

    def list_auth_users(self):
        return [dict(u) for u in self.auth_users]

    def list_suspensions(self):
        return dict(self.suspensions)

    def is_suspended(self, user_id):
        return user_id in self.suspensions

    def set_suspension(self, user_id, reason):
        self.suspensions[user_id] = reason

    def clear_suspension(self, user_id):
        self.suspensions.pop(user_id, None)

    def get_consent(self, user_id):
        row = self.consents.get(user_id)
        return dict(row) if row else None

    def save_consent(self, user_id, version):
        self.consents[user_id] = {"version": version, "agreed_at": "2026-12-04T01:00:00+00:00"}
        return dict(self.consents[user_id])

    def delete_consent(self, user_id):
        self.consents.pop(user_id, None)

    def delete_user_data(self, user_id):
        self.deleted_users.append(user_id)
        self.favorite_spots = [f for f in self.favorite_spots if f["user_id"] != user_id]
        self.local_favorites = [f for f in self.local_favorites if f["user_id"] != user_id]
        self.trips = [r for r in self.trips if r["user_id"] != user_id]
        self.chat_logs = [r for r in self.chat_logs if r["user_id"] != user_id]
        self.reviews = [r for r in self.reviews if r["user_id"] != user_id]

    def delete_auth_user(self, user_id):
        if self.fail_auth_delete:
            raise RuntimeError("auth down")
        self.deleted_auth_users.append(user_id)

    def list_trips(self, user_id):
        return [{k: r[k] for k in ("id", "title", "itinerary", "created_at")} for r in reversed(self.trips) if r["user_id"] == user_id]

    def count_trips(self, user_id):
        return sum(1 for r in self.trips if r["user_id"] == user_id)

    def add_trip(self, user_id, title, itinerary):
        row = {"id": len(self.trips) + 1, "user_id": user_id, "title": title, "itinerary": itinerary,
               "created_at": f"2026-12-07T0{len(self.trips) % 10}:00:00+00:00"}
        self.trips.append(row)
        return {k: row[k] for k in ("id", "title", "itinerary", "created_at")}

    def delete_trip(self, user_id, trip_id):
        before = len(self.trips)
        self.trips = [r for r in self.trips if not (r["user_id"] == user_id and r["id"] == trip_id)]
        return len(self.trips) < before

    def list_chat_logs(self, user_id):
        rows = [r for r in reversed(self.chat_logs) if r["user_id"] == user_id]
        return [{"id": r["id"], "title": r["title"], "created_at": r["created_at"]} for r in rows]

    def count_chat_logs(self, user_id):
        return sum(1 for r in self.chat_logs if r["user_id"] == user_id)

    def get_chat_log(self, user_id, log_id):
        row = next((r for r in self.chat_logs if r["user_id"] == user_id and r["id"] == log_id), None)
        return {k: row[k] for k in ("id", "title", "messages", "created_at")} if row else None

    def add_chat_log(self, user_id, title, messages):
        row = {"id": len(self.chat_logs) + 1, "user_id": user_id, "title": title, "messages": messages,
               "created_at": f"2026-12-04T0{len(self.chat_logs) % 10}:00:00+00:00"}
        self.chat_logs.append(row)
        return {"id": row["id"], "title": title, "created_at": row["created_at"]}

    def delete_chat_log(self, user_id, log_id):
        before = len(self.chat_logs)
        self.chat_logs = [r for r in self.chat_logs if not (r["user_id"] == user_id and r["id"] == log_id)]
        return len(self.chat_logs) < before

    def delete_all_chat_logs(self, user_id):
        self.chat_logs = [r for r in self.chat_logs if r["user_id"] != user_id]

    def list_favorite_spot_ids(self, user_id):
        return [f["spot_id"] for f in reversed(self.favorite_spots) if f["user_id"] == user_id]

    def add_favorite_spot(self, user_id, spot_id):
        if any((f["user_id"], f["spot_id"]) == (user_id, spot_id) for f in self.favorite_spots):
            return
        self.favorite_spots.append({"user_id": user_id, "spot_id": spot_id})

    def delete_favorite_spot(self, user_id, spot_id):
        self.favorite_spots = [f for f in self.favorite_spots if (f["user_id"], f["spot_id"]) != (user_id, spot_id)]

    def list_local_favorites(self, user_id):
        return [dict(f) for f in reversed(self.local_favorites) if f["user_id"] == user_id]

    def add_local_favorite(self, user_id, item_type, item_id):
        key = (user_id, item_type, item_id)
        if any((f["user_id"], f["item_type"], f["item_id"]) == key for f in self.local_favorites):
            return
        self.local_favorites.append({"user_id": user_id, "item_type": item_type, "item_id": item_id, "created_at": len(self.local_favorites)})

    def delete_local_favorite(self, user_id, item_type, item_id):
        key = (user_id, item_type, item_id)
        self.local_favorites = [f for f in self.local_favorites if (f["user_id"], f["item_type"], f["item_id"]) != key]

    # ---------- 후기 ----------
    def list_reviews(self, spot_id):
        if not self.reviews_ready:
            return []
        return [dict(r) for r in reversed(self.reviews) if r["spot_id"] == spot_id and not r["hidden"]]

    def admin_list_reviews(self):
        return [dict(r) for r in self.reviews] if self.reviews_ready else []

    def get_review(self, user_id, spot_id):
        row = next((r for r in self.reviews if r["user_id"] == user_id and r["spot_id"] == spot_id), None)
        return dict(row) if row and self.reviews_ready else None

    def _need_reviews(self):
        if not self.reviews_ready:
            from repo import ReviewsSetupMissing

            raise ReviewsSetupMissing

    def save_review(self, user_id, spot_id, rating, body):
        self._need_reviews()
        row = next((r for r in self.reviews if r["user_id"] == user_id and r["spot_id"] == spot_id), None)
        if row:
            row.update(rating=rating, body=body)  # hidden 은 그대로
            return dict(row), False
        row = {
            "id": len(self.reviews) + 1,
            "spot_id": spot_id,
            "user_id": user_id,
            "rating": rating,
            "body": body,
            "hidden": False,
            "created_at": f"2026-12-0{len(self.reviews) % 9 + 1}T00:00:00+00:00",
        }
        self.reviews.append(row)
        return dict(row), True

    def delete_review(self, user_id, spot_id):
        self._need_reviews()
        self.reviews = [r for r in self.reviews if not (r["user_id"] == user_id and r["spot_id"] == spot_id)]

    def set_review_hidden(self, review_id, hidden):
        self._need_reviews()
        row = next((r for r in self.reviews if r["id"] == review_id), None)
        if row is None:
            return None
        row["hidden"] = hidden
        return dict(row)

    def reserve_chat_request(self, user_id):
        if self.chat_request_count >= self.chat_minute_limit:
            return False, max(0, 3 - self.chat_free_used), False
        self.chat_request_count += 1
        used_free = self.chat_free_used < 3
        if used_free:
            self.chat_free_used += 1
        return True, 3 - self.chat_free_used, used_free
