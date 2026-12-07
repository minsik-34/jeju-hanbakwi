// 관리자 화면의 순수 계산: 탭 · 입력 칸 정의, 입력 글 → 서버로 보낼 값, 항목 → 화면 글.
// 화면 없이 테스트할 수 있게 컴포넌트 밖에 둡니다. (서버도 같은 규칙으로 다시 확인합니다)
import type { AdminAction, AdminItem, AdminKind } from "./types";

export type EditableKind = "breweries" | "drinks" | "products";

export const ADMIN_TABS: { kind: AdminKind; label: string }[] = [
  { kind: "breweries", label: "양조장" },
  { kind: "drinks", label: "술" },
  { kind: "products", label: "특산품" },
  { kind: "spots", label: "관광지" },
  { kind: "users", label: "사용자" },
  { kind: "reviews", label: "후기" },
];

export const isEditable = (kind: AdminKind): kind is EditableKind =>
  kind === "breweries" || kind === "drinks" || kind === "products";

export type Field = {
  name: string;
  label: string;
  type: "text" | "textarea" | "number" | "list" | "months" | "select";
  required?: boolean;
  options?: string[];
  hint?: string;
};

export const FIELDS: Record<EditableKind, Field[]> = {
  breweries: [
    { name: "name", label: "이름", type: "text", required: true },
    { name: "area", label: "지역", type: "select", required: true, options: ["제주시", "서귀포시"] },
    { name: "town", label: "읍 · 면 · 동", type: "text" },
    { name: "lat", label: "위도", type: "number", hint: "33.0 ~ 33.6, 경도와 함께 넣거나 함께 비움" },
    { name: "lng", label: "경도", type: "number", hint: "126.1 ~ 127.0" },
    { name: "drinks", label: "빚는 술", type: "list", hint: "쉼표로 구분, 등록된 술 이름만" },
    { name: "note", label: "메모", type: "textarea" },
  ],
  drinks: [
    { name: "name", label: "이름", type: "text", required: true },
    { name: "kind", label: "종류", type: "text", required: true, hint: "예: 약주, 증류식 소주" },
    { name: "strength", label: "도수", type: "text" },
    { name: "taste", label: "맛", type: "text" },
    { name: "pairing", label: "어울리는 음식", type: "list", hint: "쉼표로 구분" },
    { name: "story", label: "이야기", type: "textarea" },
  ],
  products: [
    { name: "name", label: "이름", type: "text", required: true },
    { name: "kind", label: "종류", type: "text", required: true, hint: "예: 과일, 나물" },
    { name: "area", label: "많이 나는 곳", type: "text" },
    { name: "months", label: "제철 달", type: "months", hint: "1~12, 쉼표로 구분" },
    { name: "note", label: "메모", type: "textarea" },
    { name: "image_url", label: "사진 주소", type: "text", hint: "퍼블릭 도메인 · CC0 사진만, http 로 시작" },
    { name: "image_credit", label: "사진 출처", type: "text", hint: "사진 주소를 넣으면 꼭 적기" },
    { name: "image_source_url", label: "사진 설명 쪽 주소", type: "text" },
  ],
};

export type Form = Record<string, string>;

export const emptyForm = (kind: EditableKind): Form =>
  Object.fromEntries(FIELDS[kind].map((f) => [f.name, f.type === "select" ? (f.options?.[0] ?? "") : ""]));

/** 서버 항목을 입력 칸의 글로 바꿉니다(목록은 쉼표로 이어 붙임). */
export function formFromItem(kind: EditableKind, item: AdminItem): Form {
  const form: Form = {};
  for (const f of FIELDS[kind]) {
    const value = item[f.name];
    form[f.name] = Array.isArray(value) ? value.join(", ") : value === null || value === undefined ? "" : String(value);
  }
  return form;
}

const splitList = (text: string) =>
  text
    .split(",")
    .map((part) => part.trim())
    .filter(Boolean);

export type PayloadResult = { ok: true; payload: Record<string, unknown> } | { ok: false; error: string };

/** 입력 글을 서버가 받는 모양으로. 빠진 필수 칸 · 숫자가 아닌 값은 여기서 먼저 알려 줍니다. */
export function buildPayload(kind: EditableKind, form: Form): PayloadResult {
  const payload: Record<string, unknown> = {};
  for (const f of FIELDS[kind]) {
    const text = (form[f.name] ?? "").trim();
    if (f.required && !text) return { ok: false, error: `${f.label}을(를) 입력해 주세요.` };
    if (f.type === "number") {
      const n = Number(text);
      if (text && Number.isNaN(n)) return { ok: false, error: `${f.label}은(는) 숫자로 넣어 주세요.` };
      payload[f.name] = text ? n : null;
    } else if (f.type === "list") {
      payload[f.name] = splitList(text);
    } else if (f.type === "months") {
      const months = splitList(text).map(Number);
      if (months.some((m) => !Number.isInteger(m))) return { ok: false, error: `${f.label}은(는) 숫자로 넣어 주세요.` };
      payload[f.name] = months;
    } else if (kind === "products" && f.name.startsWith("image_")) {
      payload[f.name] = text || null; // 비우면 null(사진 없음)
    } else {
      payload[f.name] = text;
    }
  }
  return { ok: true, payload };
}

/** 목록 카드의 제목과 보조 글. */
export function itemTitle(kind: AdminKind, item: AdminItem): string {
  if (kind === "reviews") return `${"★".repeat(Number(item.rating) || 0)}${"☆".repeat(5 - (Number(item.rating) || 0))} ${item.body ?? ""}`;
  return String((kind === "spots" ? item.title : kind === "users" ? item.email : item.name) ?? item.id);
}

export function itemMeta(kind: AdminKind, item: AdminItem): string {
  const join = (...parts: unknown[]) => parts.filter((p) => p !== undefined && p !== null && p !== "" && p !== false).join(" · ");
  const date = (v: unknown) => (typeof v === "string" && v ? v.slice(0, 10) : "");
  switch (kind) {
    case "breweries":
      return join(item.area, item.town, Array.isArray(item.drinks) ? item.drinks.join(", ") : "");
    case "drinks":
      return join(item.kind, item.strength);
    case "products":
      return join(item.kind, item.area, Array.isArray(item.months) && item.months.length ? `${item.months.join("·")}월` : "");
    case "spots":
      return join(item.category, item.area);
    case "reviews":
      return join(item.spot_title, item.author, date(item.created_at));
    case "users":
      return join(
        date(item.created_at) && `가입 ${date(item.created_at)}`,
        date(item.last_sign_in_at) && `최근 ${date(item.last_sign_in_at)}`,
        item.suspended_reason,
      );
  }
}

// ---------- AI 에게 시킨 일 (미리보기) ----------
const OP_LABEL = { create: "새로 만들기", update: "고치기", hide: "숨기기", unhide: "다시 보이기" } as const;
const KIND_LABEL = { breweries: "양조장", drinks: "술", products: "특산품" } as const;

/** 미리보기 카드에 보여 줄 글: 제목 한 줄 + 바뀌는 칸들. */
export function describeAction(action: AdminAction): { title: string; lines: string[] } {
  const name = typeof action.data.name === "string" && action.data.name ? action.data.name : action.id ?? "";
  const lines: string[] = [];
  if (action.op === "create" || action.op === "update") {
    for (const f of FIELDS[action.kind]) {
      const value = action.data[f.name];
      const text = Array.isArray(value) ? value.join(", ") : value === null || value === undefined ? "" : String(value);
      if (text) lines.push(`${f.label}: ${text}`);
    }
  }
  return { title: `${KIND_LABEL[action.kind]} ${OP_LABEL[action.op]} — ${name}`, lines };
}

/** 문제가 없는 할 일만 적용 대상입니다(서버도 다시 검사합니다). */
export const applicableActions = (actions: AdminAction[]) => actions.filter((a) => !a.problem);

export const THEME_LOCAL = "술·특산품";
export const hasLocalTheme = (item: AdminItem) => Array.isArray(item.theme_tags) && item.theme_tags.includes(THEME_LOCAL);
