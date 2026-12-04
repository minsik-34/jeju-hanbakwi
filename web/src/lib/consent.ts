// 개인정보 수집·이용 동의서 문구. docs/privacy-consent.md 와 같아야 합니다.
// 버전은 서버(GET /me/consent)가 정하므로 여기 두지 않습니다.

export const CONSENT_TABLE = [
  {
    label: "수집 항목",
    value:
      "이메일, 이름, 프로필 사진 주소, Google 계정 식별값, 동의 기록, 상담 이용 횟수, 찜한 술·특산품, 저장한 상담 기록(\"대화 저장\"을 누른 대화의 글)",
  },
  { label: "이용 목적", value: "로그인 사용자 구별, 무료 상담 횟수 관리, 제주 전통주·특산품 AI 상담 제공, 찜·상담 기록 다시 보기" },
  { label: "보관 기간", value: "탈퇴(계정 삭제) 시까지. 저장한 상담 기록은 직접 지우거나 동의를 철회하면 바로 지웁니다." },
  {
    label: "처리 위탁 · 국외 이전",
    value: "Supabase(로그인·DB), Vercel(호스팅), Google(로그인·Gemini 답변 생성 — 상담 내용 전송) — 모두 미국",
  },
] as const;

export const CONSENT_REFUSAL =
  "동의를 거부할 수 있어요. 거부하면 AI 상담만 이용할 수 없고, 관광지·술·특산품 보기와 AI 플래너는 그대로 쓸 수 있어요.";

export const CONSENT_ITEMS = [
  { key: "privacy", label: "위 개인정보 수집·이용에 동의합니다. (필수)" },
  { key: "over14", label: "만 14세 이상입니다. (필수)" },
] as const;

export type ConsentKey = (typeof CONSENT_ITEMS)[number]["key"];
export type ConsentChecks = Record<ConsentKey, boolean>;

export const EMPTY_CHECKS: ConsentChecks = { privacy: false, over14: false };

/** 필수 항목을 모두 체크했을 때만 "동의하고 시작하기"를 누를 수 있습니다. */
export function canAgree(checks: ConsentChecks): boolean {
  return CONSENT_ITEMS.every((item) => checks[item.key]);
}

/** "모두 동의" 체크 — 하나라도 빠졌으면 모두 켜고, 모두 켜져 있으면 모두 끕니다. */
export function toggleAll(checks: ConsentChecks): ConsentChecks {
  const next = !canAgree(checks);
  return { privacy: next, over14: next };
}
