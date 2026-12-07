import { describe, expect, it } from "vitest";
import { canSaveTrip, tripPlaceCount, tripTitle } from "./trips";
import type { ItineraryDay } from "./types";

const day = (n: number, places: number): ItineraryDay => ({
  day: n,
  date: null,
  weather: null,
  items: Array.from({ length: places }, (_, i) => ({ time: "오전", spot_id: i + 1, title: `곳${i}`, reason: "" })),
});

describe("tripTitle", () => {
  it("빈칸 · 줄바꿈을 하나로 합칩니다", () => {
    expect(tripTitle("  부모님과\n 1박   2일 ", "기본")).toBe("부모님과 1박 2일");
  });
  it("40자를 넘으면 39자 + … 로 자릅니다", () => {
    const title = tripTitle("가".repeat(50), "기본");
    expect(title).toHaveLength(40);
    expect(title.endsWith("…")).toBe(true);
  });
  it("40자는 그대로 둡니다", () => {
    expect(tripTitle("가".repeat(40), "기본")).toBe("가".repeat(40));
  });
  it("글이 비어 있으면 기본 제목을 씁니다", () => {
    expect(tripTitle("   ", "제주 2일 일정")).toBe("제주 2일 일정");
  });
});

describe("tripPlaceCount · canSaveTrip", () => {
  it("모든 날의 장소를 셉니다", () => {
    expect(tripPlaceCount([day(1, 3), day(2, 2)])).toBe(5);
  });
  it("장소가 없거나 일정이 없으면 저장할 수 없습니다", () => {
    expect(canSaveTrip([day(1, 0)])).toBe(false);
    expect(canSaveTrip(undefined)).toBe(false);
    expect(canSaveTrip([day(1, 1)])).toBe(true);
  });
});
