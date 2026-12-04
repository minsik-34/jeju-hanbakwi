import { describe, expect, it } from "vitest";
import { breweriesFor, breweryPins, currentMonth, favoriteKeys, formatMonths, toggleKey } from "./local";

describe("currentMonth", () => {
  it("한국 시간으로 달을 센다 (UTC 12월 31일 16시 = 한국 1월 1일 새벽 1시)", () => {
    expect(currentMonth(new Date("2026-12-31T16:00:00Z"))).toBe(1);
    expect(currentMonth(new Date("2026-12-31T14:00:00Z"))).toBe(12);
  });
});

describe("formatMonths", () => {
  it("해를 넘는 달도 적힌 순서 그대로", () => {
    expect(formatMonths([12, 1, 2])).toBe("12 · 1 · 2월");
  });
  it("열두 달이면 연중, 비면 빈 글자", () => {
    expect(formatMonths([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12])).toBe("연중");
    expect(formatMonths([])).toBe("");
  });
});

describe("breweriesFor", () => {
  const rows = [{ drinks: ["오메기술", "고소리술"] }, { drinks: ["감귤 와인"] }];
  it("그 술을 빚는 곳만, 고르지 않으면 전부", () => {
    expect(breweriesFor(rows, "감귤 와인")).toEqual([rows[1]]);
    expect(breweriesFor(rows, "")).toEqual(rows);
    expect(breweriesFor(rows, "없는 술")).toEqual([]);
  });
});

describe("breweryPins", () => {
  const list = [
    { id: "a", name: "가", lat: 33.4, lng: 126.3, drinks: ["오메기술"] },
    { id: "b", name: "나", lat: 33.2, lng: 126.6, drinks: ["고소리술"] },
    { id: "c", name: "다", lat: null, lng: 126.5, drinks: ["오메기술"] },
  ];
  it("위치 없는 양조장은 지도에서 뺀다", () => {
    expect(breweryPins(list, "").map((p) => p.id)).toEqual(["a", "b"]);
  });
  it("술을 안 고르면 모두, 고르면 그 술을 빚는 곳만 focused", () => {
    expect(breweryPins(list, "").every((p) => p.focused)).toBe(true);
    expect(breweryPins(list, "고소리술").map((p) => p.focused)).toEqual([false, true]);
  });
});

describe("favoriteKeys · toggleKey", () => {
  it("종류가 다르면 같은 id 라도 다른 찜", () => {
    const keys = favoriteKeys([{ type: "drink", id: "a" }]);
    expect(keys.has("drink:a")).toBe(true);
    expect(keys.has("product:a")).toBe(false);
  });
  it("켜고 끄며, 원래 모음은 그대로 둔다", () => {
    const before = favoriteKeys([{ type: "drink", id: "a" }]);
    const off = toggleKey(before, "drink:a");
    expect(off.has("drink:a")).toBe(false);
    expect(before.has("drink:a")).toBe(true);
    expect(toggleKey(off, "product:b").has("product:b")).toBe(true);
  });
});
