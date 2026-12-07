import { describe, expect, it } from "vitest";
import type { Dict } from "./core";
import { explore, labelFor, valueNames } from "./explore";
import { maps } from "./maps";
import { THEMES } from "../spots";
import { spotDetail } from "./spotDetail";

const placeholders = (s: string) => [...s.matchAll(/\{(\w+)\}/g)].map((m) => m[1]).sort();

const dicts: Record<string, Dict<string>> = { explore, spotDetail, maps, valueNames } as never;

describe.each(Object.entries(dicts))("%s 사전", (_name, dict) => {
  const keys = Object.keys(dict.ko).sort();
  it.each(["en", "ja", "zh"] as const)("%s 는 ko 와 키가 같고 비어 있지 않다", (lang) => {
    expect(Object.keys(dict[lang]).sort()).toEqual(keys);
    for (const key of keys) {
      expect(dict[lang][key].trim(), `${lang}.${key}`).not.toBe("");
      expect(placeholders(dict[lang][key]), `${lang}.${key}`).toEqual(placeholders(dict.ko[key]));
    }
  });
});

describe("labelFor", () => {
  it("아는 값은 번역하고 모르는 값은 그대로 둔다", () => {
    expect(labelFor("en", "바다")).toBe("Sea");
    expect(labelFor("ko", "동부")).toBe("동부");
    expect(labelFor("ja", "새로운값")).toBe("새로운값");
  });
  it("테마 칩은 모두 번역이 있고, 내 주제 테마가 맨 앞이다", () => {
    expect(THEMES[0]).toBe("술·특산품");
    for (const theme of THEMES) expect(Object.keys(valueNames.ko)).toContain(theme);
    expect(labelFor("en", "술·특산품")).toBe("Drinks & specialties");
  });
});
