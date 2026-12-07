// 관광지 거르기 — 서버에서 받은 목록을 화면 안에서 거르는 순수 함수입니다.
// (step-2 서버의 /spots 에는 검색·테마 거르기가 없어서 여기서 합니다)
import type { Spot } from "./types";

// 테마 칩에 보여 줄 목록 (서버의 constants.py THEMES 와 같은 값). 내 주제 테마는 눈에 띄게 맨 앞에 둡니다.
export const THEMES = ["술·특산품", "바다", "오름", "숲", "폭포", "박물관", "체험", "카페", "시장", "역사", "아이와", "사진", "드라이브"];

/** 검색어(q)가 이름·한 줄 소개에 들어 있고, 테마(theme)가 태그에 있는 관광지만 골라 돌려줍니다. 비어 있는 조건은 무시합니다. */
export function findSpots(
  spots: Spot[],
  { q = "", theme = "", area = "", indoor }: { q?: string; theme?: string; area?: string; indoor?: boolean } = {},
): Spot[] {
  const word = q.trim().toLowerCase();
  return spots.filter((spot) => {
    if (word && !`${spot.title} ${spot.one_liner}`.toLowerCase().includes(word)) return false;
    if (theme && !spot.theme_tags.includes(theme)) return false;
    if (area && spot.area !== area) return false;
    if (indoor !== undefined && spot.indoor !== indoor) return false;
    return true;
  });
}
