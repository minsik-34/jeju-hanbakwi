import { describe, expect, it } from "vitest";
import { chat } from "./chat";
import { consent, privacy } from "./consent";
import type { Dict } from "./core";
import { planner } from "./planner";

const DICTS: Record<string, Dict<string>> = { planner, chat, consent, privacy };
const placeholders = (text: string) => [...text.matchAll(/\{(\w+)\}/g)].map((m) => m[1]).sort();

describe.each(Object.entries(DICTS))("%s 사전", (_name, dict) => {
  const keys = Object.keys(dict.ko).sort();

  for (const lang of ["en", "ja", "zh"] as const) {
    it(`${lang}: 한국어와 키가 같고 비어 있지 않다`, () => {
      expect(Object.keys(dict[lang]).sort()).toEqual(keys);
      for (const key of keys) expect(dict[lang][key].trim(), key).not.toBe("");
    });

    it(`${lang}: {자리표시자}가 한국어와 같다`, () => {
      for (const key of keys) expect(placeholders(dict[lang][key]), key).toEqual(placeholders(dict.ko[key]));
    });
  }
});
