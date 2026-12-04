"use client";

import Link from "next/link";
import { useState } from "react";
import { ShieldCheck } from "lucide-react";
import { btnPrimary, card } from "@/components/ui";
import {
  CONSENT_ITEMS,
  CONSENT_REFUSAL,
  CONSENT_TABLE,
  EMPTY_CHECKS,
  canAgree,
  toggleAll,
  type ConsentChecks,
} from "@/lib/consent";

/** 가입(첫 Google 로그인) 뒤 상담 전에 보여 주는 개인정보 수집·이용 동의서. */
export function ConsentForm({
  version,
  saving,
  error,
  onAgree,
  onSignOut,
}: {
  version: string;
  saving: boolean;
  error: string | null;
  onAgree: () => void;
  onSignOut: () => void;
}) {
  const [checks, setChecks] = useState<ConsentChecks>(EMPTY_CHECKS);
  const allChecked = canAgree(checks);

  return (
    <section className={`${card} space-y-5 p-6`} aria-labelledby="consent-title">
      <div className="space-y-2">
        <div className="inline-flex items-center gap-2 rounded-pill bg-primary/10 px-3 py-1 text-sm font-semibold text-primary-dark">
          <ShieldCheck size={16} aria-hidden="true" />
          처음 한 번만 받아요
        </div>
        <h1 id="consent-title" className="text-2xl font-extrabold">개인정보 수집·이용 동의</h1>
        <p className="text-sm text-muted">AI 상담을 쓰려면 아래 내용에 동의해 주세요. (동의서 버전 {version})</p>
      </div>

      <dl className="divide-y divide-line rounded-card border border-line text-sm">
        {CONSENT_TABLE.map((row) => (
          <div key={row.label} className="grid gap-1 p-3 sm:grid-cols-[9rem_1fr]">
            <dt className="font-bold">{row.label}</dt>
            <dd className="text-muted">{row.value}</dd>
          </div>
        ))}
      </dl>
      <p className="text-sm leading-relaxed text-muted">{CONSENT_REFUSAL}</p>

      <fieldset className="space-y-3">
        <legend className="sr-only">동의 항목</legend>
        <label className="flex items-center gap-3 rounded-card bg-sand p-3 text-sm font-bold">
          <input type="checkbox" className="size-5 accent-primary" checked={allChecked} onChange={() => setChecks(toggleAll(checks))} />
          모두 동의합니다
        </label>
        {CONSENT_ITEMS.map((item) => (
          <label key={item.key} className="flex items-center gap-3 px-3 text-sm">
            <input
              type="checkbox"
              className="size-5 accent-primary"
              checked={checks[item.key]}
              onChange={(event) => setChecks({ ...checks, [item.key]: event.target.checked })}
            />
            {item.label}
          </label>
        ))}
      </fieldset>

      <p className="text-sm">
        자세한 내용은{" "}
        <Link href="/privacy" target="_blank" className="font-bold text-primary underline underline-offset-2">
          개인정보 처리방침
        </Link>
        에서 볼 수 있어요.
      </p>

      {error && <p role="alert" className="text-sm text-red-800">{error}</p>}

      <div className="flex flex-wrap items-center gap-3">
        <button type="button" className={btnPrimary} disabled={!allChecked || saving} onClick={onAgree}>
          {saving ? "저장하고 있어요..." : "동의하고 시작하기"}
        </button>
        <button type="button" onClick={onSignOut} className="text-sm underline">
          동의하지 않고 로그아웃
        </button>
      </div>
    </section>
  );
}
