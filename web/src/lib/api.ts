// 서버(api)를 부르는 곳은 이 파일 하나뿐입니다. 화면은 hooks/ 를 거쳐 여기 함수를 씁니다.
// 주소와 응답 모양은 docs/api.md 와 같습니다.
import type {
  AdminAction,
  AdminAiPlan,
  AdminApplyResult,
  AdminItem,
  AdminKind,
  AdminList,
  AdminMe,
  AdminQuery,
  BreweryList,
  ChatRequest,
  ChatResponse,
  ConsentStatus,
  DrinkList,
  ChatLog,
  ChatTurn,
  ChatLogSummary,
  GiftList,
  ItineraryDay,
  LocalFavoriteList,
  LocalItemType,
  MyReview,
  ReviewList,
  GiftRequest,
  PlanRequest,
  PlanResponse,
  ProductList,
  Season,
  Spot,
  SpotFilters,
  SpotList,
  Trip,
  Weather,
} from "./types";
import { buildQuery } from "./format";

// 배포할 때는 Vercel 의 환경변수 NEXT_PUBLIC_API_URL 에 서버 주소를 넣습니다.
export const API_URL = (process.env.NEXT_PUBLIC_API_URL || "http://localhost:8000").replace(/\/$/, "");

/** 서버가 꺼져 있거나 오류로 답하면 이 오류를 던집니다. 화면은 message 를 그대로 보여 줍니다. */
export class ApiError extends Error {
  constructor(
    message: string,
    readonly status: number, // 0 = 서버에 닿지 못함
  ) {
    super(message);
  }
}

async function requestJson<T>(path: string, init?: RequestInit): Promise<T> {
  let res: Response;
  try {
    res = await fetch(`${API_URL}${path}`, init);
  } catch {
    throw new ApiError("서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.", 0);
  }
  if (!res.ok) {
    const body = await res.json().catch(() => null);
    // detail 이 글자면 서버가 적어 준 설명을, 아니면(입력 검사 오류 목록 등) 일반 안내를 보여 줍니다.
    const detail = typeof body?.detail === "string" ? body.detail : `서버 오류가 났어요. (${res.status})`;
    throw new ApiError(detail, res.status);
  }
  return res.json() as Promise<T>;
}

async function getJson<T>(path: string, extraHeaders: Record<string, string> = {}): Promise<T> {
  return requestJson<T>(path, { headers: { Accept: "application/json", ...extraHeaders } });
}

async function postJson<T>(path: string, body: unknown, extraHeaders: Record<string, string> = {}): Promise<T> {
  return requestJson<T>(path, {
    method: "POST",
    headers: { Accept: "application/json", "Content-Type": "application/json", ...extraHeaders },
    body: JSON.stringify(body),
  });
}

async function putJson<T>(path: string, body: unknown, extraHeaders: Record<string, string> = {}): Promise<T> {
  return requestJson<T>(path, {
    method: "PUT",
    headers: { Accept: "application/json", "Content-Type": "application/json", ...extraHeaders },
    body: JSON.stringify(body),
  });
}

// ---------- 관광지 ----------
// 목록 · 검색은 서버가 거르고 커서로 이어 줍니다(next_cursor 가 null 이면 끝).
export const fetchSpotPage = (params: SpotFilters & { cursor?: string | null; limit?: number } = {}) =>
  getJson<SpotList>(`/spots${buildQuery(params)}`);

/** 지도처럼 조건에 맞는 곳을 모두 한 번에 보여야 할 때: 커서를 끝까지 따라가 이어 붙입니다. */
export async function fetchAllSpots(filters: SpotFilters = {}): Promise<SpotList> {
  const first = await fetchSpotPage({ ...filters, limit: 50 });
  const items = [...first.items];
  let cursor = first.next_cursor;
  while (cursor) {
    const next = await fetchSpotPage({ ...filters, cursor, limit: 50 });
    items.push(...next.items);
    cursor = next.next_cursor;
  }
  return { items, total: first.total, next_cursor: null };
}

export const fetchWeather = () => getJson<Weather>("/weather");

export const createPlan = (request: PlanRequest) => postJson<PlanResponse>("/agent/plan", request);

export const sendChatMessage = (request: ChatRequest, accessToken: string, personalApiKey?: string) =>
  postJson<ChatResponse>("/agent/chat", request, {
    Authorization: `Bearer ${accessToken}`,
    ...(personalApiKey ? { "X-Gemini-Api-Key": personalApiKey } : {}),
  });

// ---------- 개인정보 동의 (로그인 필요) ----------
const bearer = (accessToken: string) => ({ Authorization: `Bearer ${accessToken}` });

export const fetchConsent = (accessToken: string) => getJson<ConsentStatus>("/me/consent", bearer(accessToken));

/** 필수 두 항목은 화면에서 모두 체크했을 때만 부릅니다. 서버도 true 만 받습니다. */
export const agreeConsent = (accessToken: string, version: string) =>
  postJson<ConsentStatus>("/me/consent", { version, agree_privacy: true, over_14: true }, bearer(accessToken));

/** 철회는 본문 없는 204 라서 json 을 읽지 않습니다. */
export async function withdrawConsent(accessToken: string): Promise<void> {
  let res: Response;
  try {
    res = await fetch(`${API_URL}/me/consent`, { method: "DELETE", headers: bearer(accessToken) });
  } catch {
    throw new ApiError("서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.", 0);
  }
  if (!res.ok) throw new ApiError(`동의를 철회하지 못했어요. (${res.status})`, res.status);
}

/** 없는 번호(404)나 숫자가 아닌 번호(422)는 오류가 아니라 null — 화면은 "찾을 수 없어요"를 보여 줍니다. */
export async function fetchSpot(id: string): Promise<Spot | null> {
  try {
    return await getJson<Spot>(`/spots/${encodeURIComponent(id)}`);
  } catch (e) {
    if (e instanceof ApiError && (e.status === 404 || e.status === 422)) return null;
    throw e;
  }
}

// ---------- 내 주제: 제주 술 · 특산품 ----------
export const fetchSeason = (month: number) => getJson<Season>(`/local/season?month=${month}`);
export const fetchProducts = () => getJson<ProductList>("/local/products");
export const fetchDrinks = () => getJson<DrinkList>("/local/drinks");
export const fetchBreweries = () => getJson<BreweryList>("/local/breweries");
export const fetchGift = (request: GiftRequest) => getJson<GiftList>(`/local/gift${buildQuery(request)}`);

// ---------- 술 · 특산품 찜 (로그인 필요) ----------
export const fetchLocalFavorites = (accessToken: string) =>
  getJson<LocalFavoriteList>("/me/local-favorites", bearer(accessToken));

export const addLocalFavorite = (accessToken: string, type: LocalItemType, id: string) =>
  postJson<{ type: LocalItemType; id: string }>("/me/local-favorites", { type, id }, bearer(accessToken));

/** 찜 빼기도 본문 없는 204 라서 json 을 읽지 않습니다. */
export async function removeLocalFavorite(accessToken: string, type: LocalItemType, id: string): Promise<void> {
  let res: Response;
  try {
    res = await fetch(`${API_URL}/me/local-favorites/${type}/${encodeURIComponent(id)}`, {
      method: "DELETE",
      headers: bearer(accessToken),
    });
  } catch {
    throw new ApiError("서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.", 0);
  }
  if (!res.ok) throw new ApiError(`찜을 빼지 못했어요. (${res.status})`, res.status);
}

// ---------- 저장한 상담 기록 (로그인 · 동의 필요) ----------
export const fetchChatLogs = (accessToken: string) => getJson<ChatLogSummary[]>("/me/chats", bearer(accessToken));

export const fetchChatLog = (accessToken: string, id: number) => getJson<ChatLog>(`/me/chats/${id}`, bearer(accessToken));

export const saveChatLog = (accessToken: string, messages: ChatTurn[]) =>
  postJson<ChatLogSummary>("/me/chats", { messages }, bearer(accessToken));

/** 지우기는 본문 없는 204 라서 json 을 읽지 않습니다. 서버가 적어 준 이유(404 등)는 그대로 보여 줍니다. */
export async function deleteChatLog(accessToken: string, id: number): Promise<void> {
  let res: Response;
  try {
    res = await fetch(`${API_URL}/me/chats/${id}`, { method: "DELETE", headers: bearer(accessToken) });
  } catch {
    throw new ApiError("서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.", 0);
  }
  if (!res.ok) {
    const body = await res.json().catch(() => null);
    throw new ApiError(typeof body?.detail === "string" ? body.detail : `기록을 지우지 못했어요. (${res.status})`, res.status);
  }
}

// ---------- 회원 탈퇴 (로그인 필요) ----------
/** 내 자료와 계정을 모두 지웁니다. 본문 없는 204. 실패하면 서버가 적어 준 이유를 보여 줍니다. */
export async function deleteAccount(accessToken: string): Promise<void> {
  let res: Response;
  try {
    res = await fetch(`${API_URL}/me`, { method: "DELETE", headers: bearer(accessToken) });
  } catch {
    throw new ApiError("서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.", 0);
  }
  if (!res.ok) {
    const body = await res.json().catch(() => null);
    throw new ApiError(typeof body?.detail === "string" ? body.detail : `탈퇴를 마치지 못했어요. (${res.status})`, res.status);
  }
}

// ---------- 저장한 일정 (로그인 필요) ----------
export const fetchTrips = (accessToken: string) => getJson<Trip[]>("/me/trips", bearer(accessToken));

export const saveTrip = (accessToken: string, title: string, itinerary: ItineraryDay[]) =>
  postJson<Trip>("/me/trips", { title, itinerary }, bearer(accessToken));

/** 지우기는 본문 없는 204 라서 json 을 읽지 않습니다. */
export async function deleteTrip(accessToken: string, id: number): Promise<void> {
  let res: Response;
  try {
    res = await fetch(`${API_URL}/me/trips/${id}`, { method: "DELETE", headers: bearer(accessToken) });
  } catch {
    throw new ApiError("서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.", 0);
  }
  if (!res.ok) {
    const body = await res.json().catch(() => null);
    throw new ApiError(typeof body?.detail === "string" ? body.detail : `일정을 지우지 못했어요. (${res.status})`, res.status);
  }
}

// ---------- 관리자 (관리자 로그인 필요) ----------
// 지우기는 없고 숨기기만 있습니다. 관리자가 아니면 서버가 403 으로 답합니다.
const adminPath = (kind: AdminKind, id: string | number, tail = "") =>
  `/admin/${kind}/${encodeURIComponent(String(id))}${tail}`;

export const fetchAdminMe = (accessToken: string) => getJson<AdminMe>("/admin/me", bearer(accessToken));

export const fetchAdminPage = (accessToken: string, kind: AdminKind, query: AdminQuery = {}) =>
  getJson<AdminList>(`/admin/${kind}${buildQuery(query)}`, bearer(accessToken));

export const createAdminItem = (accessToken: string, kind: AdminKind, body: unknown) =>
  postJson<AdminItem>(`/admin/${kind}`, body, bearer(accessToken));

export const updateAdminItem = (accessToken: string, kind: AdminKind, id: string | number, body: unknown) =>
  putJson<AdminItem>(adminPath(kind, id), body, bearer(accessToken));

export const setAdminHidden = (accessToken: string, kind: AdminKind, id: string | number, hidden: boolean) =>
  putJson<AdminItem>(adminPath(kind, id, "/hidden"), { hidden }, bearer(accessToken));

export const setSpotTheme = (accessToken: string, id: string | number, on: boolean) =>
  putJson<AdminItem>(adminPath("spots", id, "/theme"), { on }, bearer(accessToken));

export const setUserSuspension = (accessToken: string, id: string, suspended: boolean, reason = "") =>
  putJson<AdminItem>(adminPath("users", id, "/suspension"), { suspended, reason }, bearer(accessToken));

// 말로 시키기: plan 은 미리보기(DB 안 바뀜), apply 는 사람이 확인한 뒤 반영합니다.
export const planAdminAi = (accessToken: string, text: string) =>
  postJson<AdminAiPlan>("/admin/ai/plan", { text }, bearer(accessToken));

export const applyAdminAi = (accessToken: string, actions: AdminAction[]) =>
  postJson<{ results: AdminApplyResult[] }>("/admin/ai/apply", { actions }, bearer(accessToken));

// ---------- 관광지 후기 ----------
export const fetchReviews = (spotId: number | string, cursor?: string | null) =>
  getJson<ReviewList>(`/spots/${encodeURIComponent(String(spotId))}/reviews${buildQuery({ cursor, limit: 10 })}`);

/** 아직 안 썼으면(404) 오류가 아니라 null. */
export async function fetchMyReview(accessToken: string, spotId: number | string): Promise<MyReview | null> {
  try {
    return await getJson<MyReview>(`/me/reviews/${encodeURIComponent(String(spotId))}`, bearer(accessToken));
  } catch (e) {
    if (e instanceof ApiError && e.status === 404) return null;
    throw e;
  }
}

/** 쓰기와 고치기를 같은 주소로 합니다(관광지당 한 사람 한 개). */
export const saveReview = (accessToken: string, spotId: number | string, rating: number, body: string) =>
  putJson<MyReview>(`/me/reviews/${encodeURIComponent(String(spotId))}`, { rating, body }, bearer(accessToken));

/** 지우기는 본문 없는 204 라서 json 을 읽지 않습니다. */
export async function deleteReview(accessToken: string, spotId: number | string): Promise<void> {
  let res: Response;
  try {
    res = await fetch(`${API_URL}/me/reviews/${encodeURIComponent(String(spotId))}`, {
      method: "DELETE",
      headers: bearer(accessToken),
    });
  } catch {
    throw new ApiError("서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.", 0);
  }
  if (!res.ok) throw new ApiError(`후기를 지우지 못했어요. (${res.status})`, res.status);
}

// ---------- 관광지 찜 (로그인 필요) ----------
export const fetchSpotFavorites = (accessToken: string) => getJson<Spot[]>("/me/favorites", bearer(accessToken));

export const addSpotFavorite = (accessToken: string, spotId: number) =>
  postJson<{ spot_id: number }>("/me/favorites", { spot_id: spotId }, bearer(accessToken));

/** 찜 빼기도 본문 없는 204 라서 json 을 읽지 않습니다. */
export async function removeSpotFavorite(accessToken: string, spotId: number): Promise<void> {
  let res: Response;
  try {
    res = await fetch(`${API_URL}/me/favorites/${spotId}`, { method: "DELETE", headers: bearer(accessToken) });
  } catch {
    throw new ApiError("서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.", 0);
  }
  if (!res.ok) throw new ApiError(`찜을 빼지 못했어요. (${res.status})`, res.status);
}
