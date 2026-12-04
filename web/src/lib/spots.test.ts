import { describe, expect, it } from "vitest";
// 테스트용 관광지 12건 (서버의 seed_step2.sql 과 같은 내용)
import sample from "./sample-spots.json";
import { findSpots } from "./spots";
import type { Spot } from "./types";

const SPOTS: Spot[] = sample;

describe("findSpots", () => {
  it("조건이 없으면 전부 돌려준다", () => {
    expect(findSpots(SPOTS)).toHaveLength(SPOTS.length);
  });
  it("검색어는 이름이나 한 줄 소개에서 찾는다", () => {
    expect(findSpots(SPOTS, { q: "폭포" }).map((s) => s.title)).toEqual(["천지연폭포"]);
  });
  it("테마는 태그에서 찾는다", () => {
    const sea = findSpots(SPOTS, { theme: "바다" });
    expect(sea.length).toBeGreaterThan(1);
    expect(sea.every((s) => s.theme_tags.includes("바다"))).toBe(true);
  });
  it("검색어와 테마를 함께 쓰면 둘 다 맞는 것만 남고, 없으면 빈 목록", () => {
    expect(findSpots(SPOTS, { q: "일출", theme: "바다" }).map((s) => s.title)).toEqual(["성산일출봉"]);
    expect(findSpots(SPOTS, { q: "없는이름" })).toEqual([]);
  });
  it("빈 목록이 오면 빈 목록", () => {
    expect(findSpots([], { q: "폭포" })).toEqual([]);
  });
  it("지역과 실내 여부를 함께 거른다", () => {
    const filtered = findSpots(SPOTS, { area: "동부", indoor: true });
    expect(filtered.length).toBeGreaterThan(0);
    expect(filtered.every((spot) => spot.area === "동부" && spot.indoor)).toBe(true);
    expect(findSpots(SPOTS, { indoor: false }).every((spot) => !spot.indoor)).toBe(true);
  });
});
