import { describe, expect, it } from "vitest";
import { applicableActions, buildPayload, describeAction, emptyForm, formFromItem, hasLocalTheme, isEditable, itemMeta, itemTitle } from "./admin";
import type { AdminAction } from "./types";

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
    expect(itemTitle("reviews", { id: 7, rating: 4, body: "맛있었어요" })).toBe("★★★★☆ 맛있었어요");
    expect(itemMeta("reviews", { id: 7, spot_title: "성산일출봉", author: "제주 여행자 0001", created_at: "2026-12-03T01:00:00+00:00" })).toBe(
      "성산일출봉 · 제주 여행자 0001 · 2026-12-03",
    );
    expect(isEditable("reviews")).toBe(false); // 후기는 고칠 수 없고 숨기기만
    expect(itemMeta("users", { id: "u", created_at: "2026-01-02T00:00:00", suspended_reason: "스팸" })).toBe("가입 2026-01-02 · 스팸");
    expect(hasLocalTheme({ id: 1, theme_tags: ["술·특산품"] })).toBe(true);
    expect(hasLocalTheme({ id: 1 })).toBe(false);
  });
});

describe("AI 에게 시킨 일", () => {
  const create: AdminAction = { op: "create", kind: "products", id: null, data: { name: "한라봉", kind: "과일", months: [12, 1], note: "" }, reason: "", problem: null };
  const bad: AdminAction = { op: "hide", kind: "drinks", id: "없는id", data: {}, reason: "", problem: "없는 항목이에요." };

  it("미리보기 글: 제목과 값이 있는 칸만", () => {
    expect(describeAction(create)).toEqual({ title: "특산품 새로 만들기 — 한라봉", lines: ["이름: 한라봉", "종류: 과일", "제철 달: 12, 1"] });
    expect(describeAction(bad)).toEqual({ title: "술 숨기기 — 없는id", lines: [] });
  });

  it("문제 있는 할 일은 적용 대상에서 뺀다", () => {
    expect(applicableActions([create, bad])).toEqual([create]);
  });
});
