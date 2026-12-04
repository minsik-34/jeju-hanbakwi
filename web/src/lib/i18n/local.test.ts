import { describe, expect, it } from "vitest";
import { local } from "./local";

const placeholders = (s: string) => [...s.matchAll(/\{(\w+)\}/g)].map((m) => m[1]).sort();

describe("local 사전", () => {
  const koKeys = Object.keys(local.ko).sort();

  for (const lang of ["en", "ja", "zh"] as const) {
    it(`${lang}: 키가 ko 와 같고 빈 값이 없다`, () => {
      expect(Object.keys(local[lang]).sort()).toEqual(koKeys);
      for (const [key, value] of Object.entries(local[lang])) {
        // 영어 달 접미사는 일부러 빈 글자
        if (key === "monthSuffix") continue;
        expect(value.trim(), `${lang}.${key}`).not.toBe("");
      }
    });

    it(`${lang}: {자리표시자} 가 ko 와 같다`, () => {
      for (const key of koKeys) {
        const k = key as keyof typeof local.ko;
        expect(placeholders(local[lang][k]), `${lang}.${key}`).toEqual(placeholders(local.ko[k]));
      }
    });
  }
});
