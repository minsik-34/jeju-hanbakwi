import { describe, expect, it } from "vitest";
import { home } from "./i18n/home";
import { translate } from "./i18n/core";
import { weatherAreaKey, weatherLabelKey } from "./weather";

// 서버(api/services/weather.py 의 describe)가 줄 수 있는 날씨 이름 전부
const SERVER_LABELS = ["맑음", "대체로 맑음", "구름 조금", "흐림", "안개", "이슬비", "비", "눈", "소나기", "뇌우"];

describe("weatherLabelKey", () => {
  it("서버의 날씨 이름은 모두 사전 키가 있고, 한국어로 되돌리면 같은 글자입니다", () => {
    for (const ko of SERVER_LABELS) {
      const key = weatherLabelKey(ko);
      expect(key).not.toBeNull();
      expect(translate(home, "ko", key!)).toBe(ko);
    }
  });

  it("영어로는 번역됩니다", () => {
    expect(translate(home, "en", weatherLabelKey("이슬비")!)).toBe("Drizzle");
  });

  it("모르는 이름은 null (화면은 서버 글자를 그대로 씀)", () => {
    expect(weatherLabelKey("우박")).toBeNull();
  });
});

describe("weatherAreaKey", () => {
  it("제주시 · 서귀포시를 번역하고 모르는 지역은 null", () => {
    expect(translate(home, "zh", weatherAreaKey("서귀포시")!)).toBe("西归浦市");
    expect(weatherAreaKey("우도")).toBeNull();
  });
});
