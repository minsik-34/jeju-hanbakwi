"use client";

// 관리자 화면: 구글 로그인 → 서버가 관리자인지 확인 → 탭(양조장 · 술 · 특산품 · 관광지 · 사용자).
// 보이는 것만 막고, 진짜 권한 확인은 서버(403)가 합니다.
import { useState } from "react";
import { AdminAiBox } from "@/components/admin/AdminAiBox";
import { AdminPanel } from "@/components/admin/AdminPanel";
import { ErrorState, Loading } from "@/components/States";
import { btnOutline, btnPrimary, card } from "@/components/ui";
import { useAdminMe } from "@/hooks/useAdmin";
import { useAuth } from "@/hooks/useAuth";
import { ADMIN_TABS } from "@/lib/admin";
import type { AdminKind } from "@/lib/types";

export default function AdminPage() {
  const auth = useAuth();
  return (
    <div className="mx-auto max-w-4xl space-y-5">
      <h1 className="text-2xl font-extrabold">관리자</h1>
      {!auth.ready ? (
        <Loading />
      ) : !auth.session ? (
        <section className={`${card} space-y-4 p-6`}>
          <p className="text-sm text-muted">관리자 구글 계정으로 로그인해 주세요.</p>
          {!auth.configured && (
            <p role="alert" className="text-sm text-red-800">
              로그인 설정이 되어 있지 않아요.
            </p>
          )}
          {auth.error && (
            <p role="alert" className="text-sm text-red-800">
              {auth.error}
            </p>
          )}
          <button type="button" className={btnPrimary} disabled={!auth.configured} onClick={() => void auth.signInWithGoogle("/admin")}>
            구글로 로그인
          </button>
        </section>
      ) : (
        <AdminGate key={auth.session.user.id} accessToken={auth.session.access_token} onSignOut={auth.signOut} />
      )}
    </div>
  );
}

function AdminGate({ accessToken, onSignOut }: { accessToken: string; onSignOut: () => Promise<void> }) {
  const me = useAdminMe(accessToken);
  const [kind, setKind] = useState<AdminKind>("breweries");
  const [refresh, setRefresh] = useState(0);

  if (me.loading) return <Loading text="관리자인지 확인하는 중..." />;
  if (me.error) {
    // 403 은 서버 오류가 아니라 "관리자가 아님"이라 다시 시도 대신 로그아웃을 권합니다.
    const denied = me.error.includes("관리자만");
    return (
      <div className="space-y-3">
        <ErrorState message={me.error} onRetry={denied ? undefined : me.retry} />
        {denied && (
          <div className="text-center">
            <button type="button" className={btnOutline} onClick={() => void onSignOut()}>
              다른 계정으로 로그인
            </button>
          </div>
        )}
      </div>
    );
  }

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-2 text-sm text-muted">
        <span>{me.data?.email}</span>
        <button type="button" className={btnOutline} onClick={() => void onSignOut()}>
          로그아웃
        </button>
      </div>
      <div role="tablist" aria-label="관리 항목" className="flex gap-2 overflow-x-auto pb-1">
        {ADMIN_TABS.map((tab) => (
          <button
            key={tab.kind}
            role="tab"
            type="button"
            aria-selected={kind === tab.kind}
            onClick={() => setKind(tab.kind)}
            className={`shrink-0 rounded-pill border px-4 py-2 text-sm font-semibold ${
              kind === tab.kind ? "border-primary bg-primary text-white" : "border-line bg-surface hover:border-primary"
            }`}
          >
            {tab.label}
          </button>
        ))}
      </div>
      <AdminAiBox accessToken={accessToken} onApplied={() => setRefresh((n) => n + 1)} />
      {/* 탭을 바꾸거나 AI 가 반영하면 목록을 새로 받습니다 */}
      <AdminPanel key={`${kind}:${refresh}`} accessToken={accessToken} kind={kind} />
    </div>
  );
}

