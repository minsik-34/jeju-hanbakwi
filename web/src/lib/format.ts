// 화면 어디서나 쓰는 "순수 함수"(같은 입력 → 같은 출력)를 모았습니다. 테스트하기 쉬워요.

/** 값이 있는 항목만 골라 "?a=1&b=2" 문자열을 만듭니다. 값이 하나도 없으면 빈 문자열. */
export function buildQuery(
  params: Record<string, string | number | boolean | undefined | null>,
): string {
  const search = new URLSearchParams();
  for (const [key, value] of Object.entries(params)) {
    if (value === undefined || value === null || value === "") continue;
    search.set(key, String(value));
  }
  const text = search.toString();
  return text ? `?${text}` : "";
}

export type FallbackTone = "sea" | "green" | "sand";

/** 사진이 없을 때 테마 태그로 대체 그림의 색 계열을 고릅니다. (바다=틸, 오름·숲=초록, 그 밖=오렌지·모래) */
export function pickFallbackTone(tags: string[]): FallbackTone {
  if (tags.some((t) => t === "바다" || t === "폭포")) return "sea";
  if (tags.some((t) => t === "오름" || t === "숲")) return "green";
  return "sand";
}

/** 일정 한 줄을 누르면 갈 곳. 관광지는 상세 화면, 양조장은 술 · 특산품 화면의 양조장 칸. */
export function itineraryHref(item: { kind?: string; spot_id: number | null }): string {
  if (item.kind === "brewery" || item.spot_id === null) return "/local#visit";
  return `/spots/${item.spot_id}`;
}

/** 대화를 저장할 수 있는지: AI 답이 하나라도 있고, 답을 기다리는 중이 아닐 때. */
export function canSaveChat(messages: { role: string }[], loading: boolean): boolean {
  return !loading && messages.some((m) => m.role === "assistant");
}

/** "2026-12-04T04:40:17Z" → "12월 4일 13:40" (한국 시간). 서버 시각은 UTC 라서 시간대를 정해 둡니다. */
export function formatSavedAt(iso: string): string {
  const parts = new Intl.DateTimeFormat("ko-KR", {
    timeZone: "Asia/Seoul",
    month: "numeric",
    day: "numeric",
    hour: "2-digit",
    minute: "2-digit",
    hourCycle: "h23",
  }).formatToParts(new Date(iso));
  const get = (type: string) => parts.find((p) => p.type === type)?.value ?? "";
  return `${get("month")}월 ${get("day")}일 ${get("hour")}:${get("minute")}`;
}
