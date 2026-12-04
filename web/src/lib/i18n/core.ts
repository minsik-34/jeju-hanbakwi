// 화면 언어(한국어 · English · 日本語 · 中文)를 다루는 순수 함수. React 없이 테스트할 수 있습니다.
// 문구는 화면마다 사전 파일(lib/i18n/*.ts)에 두고, 사전은 defineDict 로 만듭니다.

export const LANGS = [
  { code: "ko", label: "한국어" },
  { code: "en", label: "English" },
  { code: "ja", label: "日本語" },
  { code: "zh", label: "中文" },
] as const;

export type Lang = (typeof LANGS)[number]["code"];
export const DEFAULT_LANG: Lang = "ko";
export const LANG_STORAGE_KEY = "jeju-lang";

export function isLang(value: unknown): value is Lang {
  return LANGS.some((l) => l.code === value);
}

export type Dict<K extends string> = Record<Lang, Record<K, string>>;

/**
 * 사전 만들기. 한국어(ko)가 기준이고, 나머지 언어에 빠진 문구가 있으면 타입 오류로 알려 줍니다.
 * 문구 안의 {이름} 은 translate 의 params 로 바꿔 넣습니다.
 */
export function defineDict<K extends string>(
  ko: Record<K, string>,
  rest: Record<Exclude<Lang, "ko">, Record<K, string>>,
): Dict<K> {
  return { ko, ...rest };
}

/** 사전에서 문구를 찾습니다. 그 언어에 없으면 한국어, 그것도 없으면 키 이름을 돌려줍니다. */
export function translate<K extends string>(
  dict: Dict<K>,
  lang: Lang,
  key: K,
  params?: Record<string, string | number>,
): string {
  const text = dict[lang]?.[key] ?? dict.ko[key] ?? key;
  if (!params) return text;
  return text.replace(/\{(\w+)\}/g, (whole, name: string) => (name in params ? String(params[name]) : whole));
}

const ANSWER_LANG: Record<Exclude<Lang, "ko">, string> = {
  en: "English",
  ja: "Japanese (日本語)",
  zh: "Chinese (中文)",
};

/**
 * AI(상담 · 일정)에 보내는 글 뒤에 붙일 언어 지시. 한국어면 빈 글자를 돌려줍니다.
 * 서버 주소를 바꾸지 않고 선택한 언어로 답을 받기 위한 방법입니다. 장소 이름은 한국어 그대로 두라고 덧붙입니다.
 */
export function langHint(lang: Lang): string {
  if (lang === "ko") return "";
  return `\n\n(Please answer in ${ANSWER_LANG[lang]}. Keep place names as registered, in Korean, with a short translation in parentheses if helpful.)`;
}
