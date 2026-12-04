"use client";

// 개인정보 처리방침 화면의 껍데기(제목 · 안내 · 링크). page.tsx 는 metadata 때문에 서버 컴포넌트라 여기로 뺐습니다.
// 법적 본문(SECTIONS)은 한국어 그대로 두고, 다른 언어에는 한국어로 제공된다는 안내만 보여 줍니다.
import { BRAND } from "@/lib/brand";
import { privacy } from "@/lib/i18n/consent";
import { useLang, useT } from "@/lib/i18n/useLang";

export function PrivacyHeader() {
  const t = useT(privacy);
  const lang = useLang();
  return (
    <header className="space-y-2">
      <h1 className="text-2xl font-extrabold sm:text-3xl">{t("title")}</h1>
      <p className="text-sm text-muted">{t("effective", { date: "2026-12-04" })} · {BRAND.name}</p>
      {lang !== "ko" && <p className="text-sm font-semibold">{t("koreanOnly")}</p>}
      <p className="rounded-card bg-sand p-3 text-sm text-muted">
        수업용 프로젝트에서 만든 간단한 처리방침입니다. 실제 서비스로 운영하기 전에는 전문가 검토가 필요합니다.
      </p>
    </header>
  );
}

export function PrivacyDocLink() {
  const t = useT(privacy);
  return (
    <p className="text-sm">
      {t("fullDoc")}{" "}
      <a
        href="https://github.com/minsik-34/jeju-hanbakwi/blob/my-jeju/docs/privacy-policy.md"
        target="_blank"
        rel="noreferrer"
        className="font-bold text-primary underline underline-offset-2"
      >
        docs/privacy-policy.md
      </a>
    </p>
  );
}
