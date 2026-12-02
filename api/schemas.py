"""주고받는 자료의 모양. docs/api.md 와 같아야 합니다."""

from pydantic import BaseModel, Field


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
    page: int
    size: int


class Meta(BaseModel):
    themes: list[str]
    areas: list[str]
    categories: list[str]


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
