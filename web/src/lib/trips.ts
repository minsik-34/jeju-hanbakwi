// 저장한 일정의 순수 함수(화면 없이 테스트합니다).
import type { ItineraryDay } from "./types";

const TITLE_MAX = 40; // 서버의 제목 길이 제한과 같게

/** 플래너에 적은 글을 일정 제목으로. 줄바꿈 · 겹친 빈칸은 하나로, 40자를 넘으면 자르고 "…". */
export function tripTitle(message: string, fallback: string): string {
  const text = message.split(/\s+/).filter(Boolean).join(" ");
  if (!text) return fallback;
  return text.length <= TITLE_MAX ? text : `${text.slice(0, TITLE_MAX - 1)}…`;
}

/** 일정 속 장소 수(관광지 · 양조장 모두). 목록에 "2일 · 5곳" 처럼 보여 줍니다. */
export function tripPlaceCount(itinerary: ItineraryDay[]): number {
  return itinerary.reduce((sum, day) => sum + day.items.length, 0);
}

/** 저장할 수 있는 일정인지: 장소가 하나라도 있어야 합니다(서버도 빈 일정은 422). */
export function canSaveTrip(itinerary: ItineraryDay[] | undefined): boolean {
  return !!itinerary && tripPlaceCount(itinerary) > 0;
}
