// 서버(api)를 부르는 곳은 이 파일 하나뿐입니다. 화면은 hooks/ 를 거쳐 여기 함수를 씁니다.
// 주소와 응답 모양은 docs/api.md 와 같습니다.
import type { BreweryList, DrinkList, Season, Spot, SpotList } from "./types";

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

async function getJson<T>(path: string): Promise<T> {
  let res: Response;
  try {
    res = await fetch(`${API_URL}${path}`);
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

// ---------- 관광지 ----------
// step-2 서버의 /spots 는 검색·테마 거르기가 없어서, 한 번에 받아 화면 쪽 순수 함수(lib/spots.ts)로 거릅니다.
export const fetchSpots = () => getJson<SpotList>("/spots?size=50").then((body) => body.items);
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
export const fetchDrinks = () => getJson<DrinkList>("/local/drinks");
export const fetchBreweries = () => getJson<BreweryList>("/local/breweries");
