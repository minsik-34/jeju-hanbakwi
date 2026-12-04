import { describe, expect, it } from "vitest";
import { common } from "./common";
import { defineDict, DEFAULT_LANG, isLang, langHint, LANGS, translate } from "./core";

const sample = defineDict(
  { hello: "안녕하세요", count: "{n}곳을 찾았어요" },
  {
    en: { hello: "Hello", count: "Found {n} places" },
    ja: { hello: "こんにちは", count: "{n}か所見つかりました" },
    zh: { hello: "你好", count: "找到了{n}个地方" },
  },
);

describe("translate", () => {
  it("언어에 맞는 문구를 돌려준다", () => {
    expect(translate(sample, "ko", "hello")).toBe("안녕하세요");
    expect(translate(sample, "en", "hello")).toBe("Hello");
    expect(translate(sample, "ja", "hello")).toBe("こんにちは");
    expect(translate(sample, "zh", "hello")).toBe("你好");
  });
  it("{이름} 자리를 값으로 바꾼다", () => {
    expect(translate(sample, "en", "count", { n: 3 })).toBe("Found 3 places");
  });
  it("값을 주지 않은 {이름} 은 그대로 둔다", () => {
    expect(translate(sample, "ko", "count")).toBe("{n}곳을 찾았어요");
    expect(translate(sample, "ko", "count", { m: 1 })).toBe("{n}곳을 찾았어요");
  });
  it("그 언어에 문구가 없으면 한국어로, 그것도 없으면 키를 돌려준다", () => {
    const partial = { ko: { a: "가" }, en: {}, ja: {}, zh: {} } as unknown as typeof sample;
    expect(translate(partial, "en", "a" as never)).toBe("가");
    expect(translate(partial, "en", "none" as never)).toBe("none");
  });
});

describe("언어 목록", () => {
  it("한국어 · 영어 · 일본어 · 중국어 네 가지이고 기본은 한국어", () => {
    expect(LANGS.map((l) => l.code)).toEqual(["ko", "en", "ja", "zh"]);
    expect(DEFAULT_LANG).toBe("ko");
  });
  it("isLang 은 지원하는 언어만 통과시킨다", () => {
    expect(isLang("ja")).toBe(true);
    expect(isLang("fr")).toBe(false);
    expect(isLang(null)).toBe(false);
  });
});

describe("공통 사전", () => {
  it("네 언어 모두 같은 키를 가지고 비어 있지 않다", () => {
    const keys = Object.keys(common.ko).sort();
    for (const lang of LANGS) {
      expect(Object.keys(common[lang.code]).sort()).toEqual(keys);
      for (const key of keys) expect(common[lang.code][key as keyof typeof common.ko].length).toBeGreaterThan(0);
    }
  });
});

describe("langHint", () => {
  it("한국어면 아무것도 붙이지 않는다", () => expect(langHint("ko")).toBe(""));
  it("다른 언어면 그 언어로 답해 달라는 지시를 붙인다", () => {
    expect(langHint("en")).toContain("English");
    expect(langHint("ja")).toContain("Japanese");
    expect(langHint("zh")).toContain("Chinese");
  });
});
