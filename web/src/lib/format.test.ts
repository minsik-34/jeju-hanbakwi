import { describe, expect, it } from "vitest";
import { buildQuery, canSaveChat, formatSavedAt, itineraryHref, pickFallbackTone } from "./format";

describe("buildQuery", () => {
  it("값이 있는 항목만 쿼리로 만든다", () => {
    expect(buildQuery({ q: "폭포", theme: "", area: undefined, page: 2 })).toBe("?q=%ED%8F%AD%ED%8F%AC&page=2");
  });
  it("값이 하나도 없으면 빈 문자열", () => {
    expect(buildQuery({ q: "", theme: undefined })).toBe("");
  });
  it("false 도 값으로 취급한다 (indoor=false)", () => {
    expect(buildQuery({ indoor: false })).toBe("?indoor=false");
  });
});

describe("pickFallbackTone", () => {
  it("바다·폭포는 sea", () => expect(pickFallbackTone(["사진", "바다"])).toBe("sea"));
  it("오름·숲은 green", () => expect(pickFallbackTone(["오름"])).toBe("green"));
  it("그 밖은 sand", () => expect(pickFallbackTone(["카페"])).toBe("sand"));
  it("태그가 없어도 sand", () => expect(pickFallbackTone([])).toBe("sand"));
});

describe("itineraryHref", () => {
  it("관광지는 상세 화면, 예전 일정(kind 없음)도 관광지로", () => {
    expect(itineraryHref({ kind: "spot", spot_id: 3 })).toBe("/spots/3");
    expect(itineraryHref({ spot_id: 7 })).toBe("/spots/7");
  });
  it("양조장은 술 · 특산품 화면의 양조장 칸", () => {
    expect(itineraryHref({ kind: "brewery", spot_id: null })).toBe("/local#visit");
  });
});

describe("canSaveChat", () => {
  it("AI 답이 있고 기다리는 중이 아닐 때만 저장할 수 있다", () => {
    expect(canSaveChat([], false)).toBe(false);
    expect(canSaveChat([{ role: "user" }], false)).toBe(false);
    expect(canSaveChat([{ role: "user" }, { role: "assistant" }], false)).toBe(true);
    expect(canSaveChat([{ role: "user" }, { role: "assistant" }], true)).toBe(false);
  });
});

describe("formatSavedAt", () => {
  it("서버의 UTC 시각을 한국 시간으로 보여 준다", () => {
    expect(formatSavedAt("2026-12-04T04:40:17Z")).toBe("12월 4일 13:40");
    expect(formatSavedAt("2026-12-31T15:05:00Z")).toBe("1월 1일 00:05");
  });
});
