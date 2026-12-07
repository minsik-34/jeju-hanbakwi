import { describe, expect, it } from "vitest";
import { inSeason, seasonRows, seasonSpans, sortForMonth } from "./calendar";

const products = [
  { id: "tangerine", name: "노지 감귤", kind: "과일", months: [10, 11, 12, 1] },
  { id: "hallabong", name: "한라봉", kind: "과일", months: [12, 1, 2, 3] },
  { id: "blackpork", name: "흑돼지", kind: "축산물", months: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12] },
  { id: "none", name: "제철 없음", kind: "기타", months: [] },
];

describe("seasonRows", () => {
  it("제철 달을 12칸으로, 빈 것과 연중도 남긴다", () => {
    const rows = seasonRows(products);
    expect(rows).toHaveLength(4);
    expect(rows[0].cells.map((c, i) => (c ? i + 1 : 0)).filter(Boolean)).toEqual([1, 10, 11, 12]);
    expect(rows[2].allYear).toBe(true);
    expect(rows[3].cells.some(Boolean)).toBe(false);
    expect(rows[3].allYear).toBe(false);
  });
});

describe("inSeason", () => {
  const rows = seasonRows(products);
  it("그 달 제철만, 연중은 뺀다", () => {
    expect(inSeason(rows, 12).map((r) => r.id)).toEqual(["tangerine", "hallabong"]);
    expect(inSeason(rows, 1).map((r) => r.id)).toEqual(["tangerine", "hallabong"]); // 해를 넘는 달
    expect(inSeason(rows, 7)).toEqual([]);
  });
});

describe("sortForMonth", () => {
  const rows = seasonRows(products);
  it("제철을 위로, 나머지는 원래 순서, 원본은 그대로", () => {
    const sorted = sortForMonth(rows, 3);
    expect(sorted.map((r) => r.id)).toEqual(["hallabong", "tangerine", "blackpork", "none"]);
    expect(rows.map((r) => r.id)).toEqual(["tangerine", "hallabong", "blackpork", "none"]);
  });
});

describe("seasonSpans", () => {
  const cells = (months: number[]) => Array.from({ length: 12 }, (_, i) => months.includes(i + 1));
  it("해를 넘는 겨울은 한 구간", () => {
    expect(seasonSpans(cells([10, 11, 12, 1]))).toEqual([{ from: 10, to: 1 }]);
    expect(seasonSpans(cells([12, 1, 2, 3]))).toEqual([{ from: 12, to: 3 }]);
  });
  it("떨어진 달은 여러 구간", () => {
    expect(seasonSpans(cells([3, 4, 9]))).toEqual([
      { from: 3, to: 4 },
      { from: 9, to: 9 },
    ]);
  });
  it("연중이거나 비면 빈 목록", () => {
    expect(seasonSpans(cells([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]))).toEqual([]);
    expect(seasonSpans(cells([]))).toEqual([]);
  });
  it("1월부터 12월까지 한 구간이어도(쉬는 달 하나) 맞게", () => {
    expect(seasonSpans(cells([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]))).toEqual([{ from: 1, to: 11 }]);
  });
});
