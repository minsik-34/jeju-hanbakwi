import { describe, expect, it } from "vitest";
import { buildQuery, itineraryHref, pickFallbackTone } from "./format";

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
