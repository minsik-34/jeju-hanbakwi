import { describe, expect, it } from "vitest";
import { LANGS } from "./core";
import { home } from "./home";
import { spot } from "./spot";

const placeholders = (s: string) => (s.match(/\{\w+\}/g) ?? []).sort();

describe.each([
  ["home", home],
  ["spot", spot],
])("%s 사전", (_name, dict) => {
  const koKeys = Object.keys(dict.ko).sort();
  for (const { code } of LANGS) {
    if (code === "ko") continue;
    it(`${code} 는 ko 와 키가 같고 비어 있지 않으며 {자리표시자}가 같다`, () => {
      expect(Object.keys(dict[code]).sort()).toEqual(koKeys);
      for (const key of koKeys) {
        const value = (dict[code] as Record<string, string>)[key];
        expect(value.trim(), key).not.toBe("");
        expect(placeholders(value), key).toEqual(placeholders((dict.ko as Record<string, string>)[key]));
      }
    });
  }
});
