"""주고받는 자료의 모양. docs/api.md 와 같아야 합니다."""

import datetime as dt
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator


class Spot(BaseModel):
    id: int
    title: str
    category: str
    area: str
    address: str = ""
    lat: float | None = None
    lng: float | None = None
    image_url: str | None = None
    image_credit: str | None = None       # 사진 출처 표시 (저작자 · 라이선스)
    image_source_url: str | None = None   # 사진 원본 설명 쪽 주소
    overview: str = ""
    one_liner: str = ""
    theme_tags: list[str] = []
    indoor: bool = False


class SpotList(BaseModel):
    items: list[Spot]
    total: int
    next_cursor: str | None = None  # None 이면 끝


class Meta(BaseModel):
    themes: list[str]
    areas: list[str]
    categories: list[str]


class WeatherDay(BaseModel):
    date: dt.date
    label: str
    icon: Literal["sun", "cloud", "rain", "snow", "fog"]
    temp_min: float | None = None
    temp_max: float | None = None
    rain_prob: int | None = None


class WeatherArea(BaseModel):
    area: str
    days: list[WeatherDay]


class Weather(BaseModel):
    rainy_today: bool
    message: str
    areas: list[WeatherArea]


class Status(BaseModel):
    database: Literal["ok", "error"]
    spots: int | None = None
    ai: Literal["ai", "rule"]
    login: Literal["on", "off"]
    photos: int


class PlanRequest(BaseModel):
    message: str = Field(min_length=1, max_length=500)
    days: int = Field(default=2, ge=1, le=3)
    companions: str | None = Field(default=None, max_length=30)
    start_date: dt.date | None = None
    # 내 주제(술 · 특산품)를 일정에 넣기: brewery = 양조장 들르기, season = 제철 특산품 맛보기(시장)
    include: list[Literal["brewery", "season"]] = Field(default_factory=list, max_length=2)
    # 비어 있지 않으면 이 관광지들 안에서만 일정을 짭니다("찜한 곳으로 일정 짜기"). 공개 자료의 번호라 로그인은 필요 없습니다.
    spot_ids: list[int] = Field(default_factory=list, max_length=30)

    @field_validator("message")
    @classmethod
    def message_must_not_be_blank(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("여행 요청을 입력해 주세요.")
        return value


class ItineraryItem(BaseModel):
    time: Literal["오전", "점심", "오후", "저녁"]
    # 양조장은 관광지(spots)가 아니라 따로 표(local_breweries)에 있어 종류로 나눕니다.
    kind: Literal["spot", "brewery"] = "spot"
    spot_id: int | None = None
    brewery_id: str | None = None
    title: str
    reason: str


class ItineraryDay(BaseModel):
    day: int
    date: dt.date | None = None
    weather: str | None = None
    items: list[ItineraryItem]


class PlanResponse(BaseModel):
    mode: Literal["ai", "rule"]
    answer: str
    itinerary: list[ItineraryDay]
    sources: list[Spot]


class SaveTripRequest(BaseModel):
    title: str = Field(min_length=1, max_length=40)
    itinerary: list[ItineraryDay] = Field(min_length=1, max_length=3)

    @field_validator("title")
    @classmethod
    def title_not_blank(cls, value: str) -> str:
        value = " ".join(value.split())
        if not value:
            raise ValueError("제목을 적어 주세요.")
        return value

    @field_validator("itinerary")
    @classmethod
    def items_per_day(cls, value: list[ItineraryDay]) -> list[ItineraryDay]:
        if any(not 1 <= len(day.items) <= 8 for day in value):
            raise ValueError("하루 항목은 1~8개여야 합니다.")
        return value


class Trip(BaseModel):
    id: int
    title: str
    itinerary: list[ItineraryDay]
    created_at: dt.datetime


class ChatMessage(BaseModel):
    role: Literal["user", "assistant"]
    content: str = Field(min_length=1, max_length=500)

    @field_validator("content")
    @classmethod
    def content_must_not_be_blank(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("메시지를 입력해 주세요.")
        return value


class SavedChatMessage(ChatMessage):
    # 저장할 때는 AI 답(최대 4000자)도 담으므로 상담 요청보다 길게 받습니다.
    content: str = Field(min_length=1, max_length=4000)


class SavedChatRequest(BaseModel):
    messages: list[SavedChatMessage] = Field(min_length=1, max_length=40)


class ChatLogSummary(BaseModel):
    id: int
    title: str
    created_at: dt.datetime


class ChatLog(ChatLogSummary):
    messages: list[SavedChatMessage]


class ChatRequest(BaseModel):
    messages: list[ChatMessage] = Field(min_length=1, max_length=10)

    @field_validator("messages")
    @classmethod
    def last_message_must_be_from_user(cls, value: list[ChatMessage]) -> list[ChatMessage]:
        if value[-1].role != "user":
            raise ValueError("마지막 메시지는 사용자 질문이어야 합니다.")
        return value


class ChatResponse(BaseModel):
    answer: str
    free_remaining: int = Field(default=3, ge=0, le=3)
    used_personal_key: bool = False


# ---------- 개인정보 수집 · 이용 동의 ----------

class ConsentStatus(BaseModel):
    version: str                      # 지금 동의서 버전
    agreed: bool                      # 그 버전에 동의했는지
    agreed_at: dt.datetime | None = None


class ConsentRequest(BaseModel):
    version: str = Field(min_length=1, max_length=20)  # 화면이 보여 준 동의서 버전
    agree_privacy: Literal[True]      # 필수 항목이라 true 만 받습니다
    over_14: Literal[True]


# ---------- 술 · 특산품 찜 ----------
class FavoriteSpotRequest(BaseModel):
    spot_id: int


class LocalFavoriteRequest(BaseModel):
    type: Literal["drink", "product"]
    id: str = Field(min_length=1, max_length=60)


class LocalFavorite(BaseModel):
    type: Literal["drink", "product"]
    id: str
    name: str
    kind: str = ""


class LocalFavoriteList(BaseModel):
    items: list[LocalFavorite]


# ---------- 내 주제: 제주 술 · 특산품 ----------

class Flower(BaseModel):
    id: str
    name: str
    months: list[int] = []   # 피는 달 (1~12)
    story: str = ""


class Drink(BaseModel):
    id: str
    name: str
    kind: str
    strength: str = ""       # 도수 (대략, 글)
    story: str = ""
    taste: str = ""
    pairing: list[str] = []  # 어울리는 음식


class Product(BaseModel):
    id: str
    name: str
    kind: str
    area: str = ""
    months: list[int] = []   # 제철 달 (1~12)
    note: str = ""
    # 사진(004_local_product_images.sql). 없으면 null → 화면은 대체 그림. 있으면 출처를 함께 보여 줍니다.
    image_url: str | None = None
    image_credit: str | None = None
    image_source_url: str | None = None


class Brewery(BaseModel):
    id: str
    name: str
    area: str
    town: str = ""
    lat: float | None = None
    lng: float | None = None
    drinks: list[str] = []   # 빚는 술 이름
    note: str = ""


class DrinkList(BaseModel):
    notice: str
    items: list[Drink]


class ProductList(BaseModel):
    notice: str
    month: int | None = None  # 고른 달 (없으면 전체)
    items: list[Product]


class BreweryList(BaseModel):
    notice: str
    drink: str | None = None  # 고른 술 이름 (없으면 전체)
    items: list[Brewery]


class Season(BaseModel):
    notice: str
    month: int
    flowers: list[Flower]
    products: list[Product]


class GiftItem(BaseModel):
    type: Literal["product", "drink"]
    id: str
    name: str
    kind: str = ""
    reason: str


class GiftList(BaseModel):
    notice: str
    month: int
    note: str  # 가격이 없어 개수로만 맞췄다는 안내 등
    items: list[GiftItem]


# ---------- 관리자 (docs/api.md "관리자 주소") ----------
class _AdminInput(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True)  # 앞뒤 공백은 지움


class BreweryInput(_AdminInput):
    name: str = Field(min_length=1, max_length=60)
    area: Literal["제주시", "서귀포시"]
    town: str = Field(default="", max_length=30)
    lat: float | None = None
    lng: float | None = None
    drinks: list[str] = Field(default=[], max_length=20)
    note: str = Field(default="", max_length=500)


class DrinkInput(_AdminInput):
    name: str = Field(min_length=1, max_length=60)
    kind: str = Field(min_length=1, max_length=30)
    strength: str = Field(default="", max_length=30)
    story: str = Field(default="", max_length=1000)
    taste: str = Field(default="", max_length=300)
    pairing: list[str] = Field(default=[], max_length=20)


class ProductInput(_AdminInput):
    name: str = Field(min_length=1, max_length=60)
    kind: str = Field(min_length=1, max_length=30)
    area: str = Field(default="", max_length=30)
    months: list[int] = Field(default=[], max_length=12)
    note: str = Field(default="", max_length=500)
    image_url: str | None = Field(default=None, max_length=500)
    image_credit: str | None = Field(default=None, max_length=200)
    image_source_url: str | None = Field(default=None, max_length=500)


class ReviewInput(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True)
    rating: int = Field(ge=1, le=5)
    body: str = Field(min_length=1, max_length=200)


class Review(BaseModel):
    id: int
    author: str  # 이메일 · 사용자 ID 대신 늘 같은 익명 이름
    rating: int
    body: str
    created_at: str


class MyReview(Review):
    hidden: bool = False


class ReviewList(BaseModel):
    items: list[Review]
    total: int
    average: float | None = None  # 후기가 없으면 None
    next_cursor: str | None = None


class HiddenRequest(BaseModel):
    hidden: bool


class ThemeRequest(BaseModel):
    on: bool


class SuspensionRequest(BaseModel):
    suspended: bool
    reason: str = Field(default="", max_length=200)


class AdminList(BaseModel):
    items: list[dict]
    total: int
    next_cursor: str | None = None


# ---------- 관리자 AI (docs/api.md "말로 시키기") ----------
class AdminAiRequest(BaseModel):
    text: str = Field(min_length=1, max_length=1000)

    @field_validator("text")
    @classmethod
    def not_blank(cls, value: str) -> str:
        if not value.strip():
            raise ValueError("시킬 내용을 적어 주세요.")
        return value.strip()


class AdminAction(BaseModel):
    op: Literal["create", "update", "hide", "unhide"]
    kind: Literal["breweries", "drinks", "products"]
    id: str | None = None
    data: dict = {}
    reason: str = Field(default="", max_length=300)
    problem: str | None = None  # 적용할 수 없는 이유(있으면 건너뜀)


class AdminAiPlan(BaseModel):
    message: str
    actions: list[AdminAction]


class AdminApplyRequest(BaseModel):
    actions: list[AdminAction] = Field(max_length=10)


class AdminApplyResult(BaseModel):
    ok: bool
    message: str
    item: dict | None = None


class AdminApplyResponse(BaseModel):
    results: list[AdminApplyResult]
