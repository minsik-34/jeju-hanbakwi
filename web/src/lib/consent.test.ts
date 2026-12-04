import { describe, expect, it } from "vitest";
import { CONSENT_ITEMS, EMPTY_CHECKS, canAgree, toggleAll } from "./consent";

describe("canAgree", () => {
  it("필수 항목을 모두 체크해야 동의할 수 있다", () => {
    expect(canAgree(EMPTY_CHECKS)).toBe(false);
    expect(canAgree({ privacy: true, over14: false })).toBe(false);
    expect(canAgree({ privacy: false, over14: true })).toBe(false);
    expect(canAgree({ privacy: true, over14: true })).toBe(true);
  });

  it("필수 항목은 처리방침 동의와 만 14세 이상 두 가지다", () => {
    expect(CONSENT_ITEMS.map((item) => item.key)).toEqual(["privacy", "over14"]);
  });
});

describe("toggleAll", () => {
  it("하나라도 빠졌으면 모두 켜고, 모두 켜져 있으면 모두 끈다", () => {
    expect(toggleAll(EMPTY_CHECKS)).toEqual({ privacy: true, over14: true });
    expect(toggleAll({ privacy: true, over14: false })).toEqual({ privacy: true, over14: true });
    expect(toggleAll({ privacy: true, over14: true })).toEqual({ privacy: false, over14: false });
  });
});
