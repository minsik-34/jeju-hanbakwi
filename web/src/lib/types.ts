// docs/api.md 의 "자료 모양"을 그대로 옮긴 타입입니다. (임시 데이터 sample-spots.json 도 이 모양입니다)

export type Spot = {
  id: number;
  title: string;
  category: string;
  area: string;
  address: string;
  lat: number;
  lng: number;
  image_url: string | null; // 사진이 없으면 null → 대체 그림
  image_credit: string | null; // 사진 저작자·라이선스. 있으면 상세에서 반드시 표시
  image_source_url: string | null; // 사진 원본 설명 쪽 주소
  overview: string;
  one_liner: string;
  theme_tags: string[];
  indoor: boolean;
};

// 커서 방식: next_cursor 가 null 이면 끝. total 은 조건에 맞는 전체 개수.
export type SpotList = { items: Spot[]; total: number; next_cursor: string | null };

/** 서버가 거르는 조건. 비어 있는 것은 보내지 않습니다. */
export type SpotFilters = { q?: string; theme?: string; area?: string; category?: string; indoor?: boolean };

export type WeatherDay = {
  date: string;
  label: string;
  icon: "sun" | "cloud" | "rain" | "snow" | "fog";
  temp_min: number | null;
  temp_max: number | null;
  rain_prob: number | null;
};

export type Weather = {
  rainy_today: boolean;
  message: string;
  areas: { area: string; days: WeatherDay[] }[];
};

export type PlanRequest = {
  message: string;
  days: 1 | 2 | 3;
  companions?: string;
  start_date?: string;
  include?: PlanInclude[]; // 술 · 특산품을 일정에 넣기
  spot_ids?: number[]; // 이 관광지들 안에서만 짜기(찜한 곳으로 일정 짜기)
};

// brewery = 양조장 들르기, season = 제철 특산품 맛보기(시장)
export type PlanInclude = "brewery" | "season";

export type ItineraryItem = {
  time: "오전" | "점심" | "오후" | "저녁";
  kind?: "spot" | "brewery"; // 예전에 저장한 일정에는 없음 → 관광지로 봅니다
  spot_id: number | null;
  brewery_id?: string | null;
  title: string;
  reason: string;
};

export type ItineraryDay = {
  day: number;
  date: string | null;
  weather: string | null;
  items: ItineraryItem[];
};

export type PlanResponse = {
  mode: "ai" | "rule";
  answer: string;
  itinerary: ItineraryDay[];
  sources: Spot[];
};

/** 저장한 일정 (GET · POST /me/trips) */
export type Trip = {
  id: number;
  title: string;
  itinerary: ItineraryDay[];
  created_at: string;
};

export type ChatTurn = { role: "user" | "assistant"; content: string };
export type ChatRequest = { messages: ChatTurn[] };
export type ChatResponse = { answer: string; free_remaining: number; used_personal_key: boolean };

/** 개인정보 수집·이용 동의 상태 (GET /me/consent) */
export type ConsentStatus = { version: string; agreed: boolean; agreed_at: string | null };

// ---------- 내 주제: 제주 술 · 특산품 (docs/api.md 의 "내 주제" 절) ----------

export type Flower = { id: string; name: string; months: number[]; story: string };

export type Drink = {
  id: string;
  name: string;
  kind: string;
  strength: string; // 도수 (대략, 글)
  story: string;
  taste: string;
  pairing: string[]; // 어울리는 음식
};

export type Product = {
  id: string;
  name: string;
  kind: string;
  area: string;
  months: number[];
  note: string;
  // 사진(퍼블릭 도메인 · CC0, 같은 종류의 예시 사진). 없으면 null → 대체 그림
  image_url?: string | null;
  image_credit?: string | null;
  image_source_url?: string | null;
};

export type Brewery = {
  id: string;
  name: string;
  area: string;
  town: string;
  lat: number | null;
  lng: number | null;
  drinks: string[]; // 빚는 술 이름 (Drink.name)
  note: string;
};

// notice 는 학습용 · 음주 안내. 화면 맨 위에 늘 보여 줍니다.
export type DrinkList = { notice: string; items: Drink[] };
export type BreweryList = { notice: string; drink: string | null; items: Brewery[] };
export type ProductList = { notice: string; month: number | null; items: Product[] };
export type Season = { notice: string; month: number; flowers: Flower[]; products: Product[] };

// 선물 고르기 (GET /local/gift). 가격 자료가 없어 예산은 고르는 개수(1~3개)입니다.
export type GiftBudget = "small" | "mid" | "big";
export type GiftRecipient = "부모님" | "친구" | "동료" | "아이";
export type GiftRequest = { budget: GiftBudget; recipient: GiftRecipient; drink: boolean; month: number };
export type GiftItem = { type: "product" | "drink"; id: string; name: string; kind: string; reason: string };
export type GiftList = { notice: string; month: number; note: string; items: GiftItem[] };

// 술 · 특산품 찜 (/me/local-favorites, 로그인 필요)
export type LocalItemType = "drink" | "product";
export type LocalFavorite = { type: LocalItemType; id: string; name: string; kind: string };
export type LocalFavoriteList = { items: LocalFavorite[] };

// 저장한 상담 기록 (/me/chats, 로그인 · 동의 필요). "대화 저장"을 누를 때만 저장합니다.
export type ChatLogSummary = { id: number; title: string; created_at: string };
export type ChatLog = ChatLogSummary & { messages: ChatTurn[] };

// ---------- 관리자 (docs/api.md "관리자 주소") ----------
export type AdminKind = "breweries" | "drinks" | "products" | "spots" | "users" | "reviews";
export type AdminMe = { id: string; email: string; admin: true };
/** 종류마다 칸이 달라 느슨하게 둡니다. 어떤 칸을 보여 줄지는 lib/admin.ts 가 정합니다. */
export type AdminItem = { id: string | number; hidden?: boolean; suspended?: boolean; [key: string]: unknown };
export type AdminList = { items: AdminItem[]; total: number; next_cursor: string | null };
export type AdminQuery = { q?: string; hidden?: boolean; suspended?: boolean; cursor?: string | null; limit?: number };

// ---------- 관리자 AI (docs/api.md "말로 시키기") ----------
export type AdminAction = {
  op: "create" | "update" | "hide" | "unhide";
  kind: "breweries" | "drinks" | "products";
  id: string | null;
  data: Record<string, unknown>;
  reason: string;
  problem: string | null; // 있으면 적용되지 않음
};
export type AdminAiPlan = { message: string; actions: AdminAction[] };
export type AdminApplyResult = { ok: boolean; message: string; item: AdminItem | null };

// ---------- 관광지 후기 ----------
/** 이메일 · 사용자 ID 는 오지 않고, author 는 사용자마다 늘 같은 익명 이름입니다. */
export type Review = { id: number; author: string; rating: number; body: string; created_at: string };
/** 내 후기. 관리자가 숨겼으면 hidden 이 true (나에게만 보입니다). */
export type MyReview = Review & { hidden: boolean };
/** average 는 후기가 없으면 null. next_cursor 가 null 이면 끝. */
export type ReviewList = { items: Review[]; total: number; average: number | null; next_cursor: string | null };
