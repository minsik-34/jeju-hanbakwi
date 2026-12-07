import { describe, expect, it } from "vitest";
import { buildPayload, emptyForm, formFromItem, hasLocalTheme, itemMeta, itemTitle } from "./admin";

describe("buildPayload", () => {
  it("빈 이름은 서버에 보내기 전에 막는다", () => {
    const r = buildPayload("breweries", { ...emptyForm("breweries"), name: "  " });
    expect(r).toEqual({ ok: false, error: "이름을(를) 입력해 주세요." });
  });

  it("양조장: 쉼표 목록과 좌표를 숫자로, 빈 좌표는 null", () => {
    const form = { ...emptyForm("breweries"), name: "새 양조장", town: " 한림읍 ", lat: "33.4", lng: "126.3", drinks: "오메기술, 고소리술 ," };
    expect(buildPayload("breweries", form)).toEqual({
      ok: true,
      payload: { name: "새 양조장", area: "제주시", town: "한림읍", lat: 33.4, lng: 126.3, drinks: ["오메기술", "고소리술"], note: "" },
    });
    const none = buildPayload("breweries", { ...form, lat: "", lng: "" });
    expect(none.ok && none.payload.lat).toBeNull();
  });

  it("숫자가 아닌 좌표 · 제철 달은 알려 준다", () => {
    expect(buildPayload("breweries", { ...emptyForm("breweries"), name: "a", lat: "abc" }).ok).toBe(false);
    const bad = buildPayload("products", { ...emptyForm("products"), name: "a", kind: "과일", months: "1, x" });
    expect(bad).toEqual({ ok: false, error: "제철 달은(는) 숫자로 넣어 주세요." });
  });

  it("특산품: 제철 달은 숫자 목록, 비운 사진 칸은 null", () => {
    const r = buildPayload("products", { ...emptyForm("products"), name: "감귤", kind: "과일", months: "10, 11,12" });
    expect(r.ok && r.payload.months).toEqual([10, 11, 12]);
    expect(r.ok && r.payload.image_url).toBeNull();
  });
});

describe("항목 → 화면", () => {
  it("서버 항목을 입력 칸 글로 바꾼다", () => {
    const form = formFromItem("products", { id: "p", name: "감귤", kind: "과일", months: [10, 11], image_url: null });
    expect(form).toMatchObject({ name: "감귤", months: "10, 11", image_url: "" });
  });

  it("제목 · 보조 글 · 주제 태그", () => {
    expect(itemTitle("spots", { id: 1, title: "성산일출봉" })).toBe("성산일출봉");
    expect(itemTitle("users", { id: "u", email: "a@b.c" })).toBe("a@b.c");
    expect(itemMeta("products", { id: "p", kind: "과일", area: "서귀포", months: [10, 11] })).toBe("과일 · 서귀포 · 10·11월");
    expect(itemMeta("users", { id: "u", created_at: "2026-01-02T00:00:00", suspended_reason: "스팸" })).toBe("가입 2026-01-02 · 스팸");
    expect(hasLocalTheme({ id: 1, theme_tags: ["술·특산품"] })).toBe(true);
    expect(hasLocalTheme({ id: 1 })).toBe(false);
  });
});
