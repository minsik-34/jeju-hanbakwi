// 내 주제(제주 술 · 특산품) 화면의 순수 함수.

export const MONTHS = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];

/** 한국 시간 기준 이번 달(1~12). 서버(Vercel)는 UTC 라서 시간대를 정해 둡니다. */
export function currentMonth(now: Date = new Date()): number {
  return Number(new Intl.DateTimeFormat("en-US", { timeZone: "Asia/Seoul", month: "numeric" }).format(now));
}

/** [12, 1, 2] → "12 · 1 · 2월". 열두 달 모두면 "연중". 비면 빈 글자. */
export function formatMonths(months: number[]): string {
  if (months.length === 0) return "";
  if (MONTHS.every((m) => months.includes(m))) return "연중";
  return `${months.join(" · ")}월`;
}

/** 그 술을 빚는 양조장만. 술을 고르지 않았으면(빈 글자) 전부. */
export function breweriesFor<T extends { drinks: string[] }>(breweries: T[], drink: string): T[] {
  return drink ? breweries.filter((b) => b.drinks.includes(drink)) : breweries;
}

export type BreweryPin = { id: string; name: string; lat: number; lng: number; focused: boolean };

/** 지도에 꽂을 양조장 핀. 위치 없는 곳은 빼고, 고른 술을 빚는 곳만 focused(지도가 그곳으로 이동). 술을 안 골랐으면 모두 focused. */
export function breweryPins(breweries: { id: string; name: string; lat: number | null; lng: number | null; drinks: string[] }[], drink: string): BreweryPin[] {
  return breweries.flatMap((b) =>
    b.lat !== null && b.lng !== null ? [{ id: b.id, name: b.name, lat: b.lat, lng: b.lng, focused: !drink || b.drinks.includes(drink) }] : [],
  );
}
