"use client";

// 개인정보 처리방침 맨 아래의 "회원 탈퇴" 칸. 누르기 전에 한 번 더 묻습니다(되돌릴 수 없으므로).
import { card } from "@/components/ui";
import { useAuth } from "@/hooks/useAuth";
import { useDeleteAccount } from "@/hooks/useDeleteAccount";
import { account } from "@/lib/i18n/account";
import { useT } from "@/lib/i18n/useLang";

export function AccountDelete() {
  const t = useT(account);
  const auth = useAuth();
  const leave = useDeleteAccount(auth.session?.access_token ?? null, auth.signOut);
  if (!auth.ready || !auth.configured) return null;

  return (
    <section id="leave" aria-labelledby="leave-heading" className={`${card} scroll-mt-24 space-y-3 border-primary/30 p-5`}>
      <h2 id="leave-heading" className="font-bold">{t("title")}</h2>
      {leave.done ? (
        <p role="status" className="text-sm text-secondary">{t("done")}</p>
      ) : !auth.session ? (
        <p className="text-sm text-muted">{t("loginNeeded")}</p>
      ) : (
        <>
          <p className="text-sm leading-relaxed text-muted">{t("desc")}</p>
          <button
            type="button"
            disabled={leave.busy}
            onClick={() => {
              if (window.confirm(t("confirm"))) void leave.remove();
            }}
            className="rounded-pill border border-primary-dark px-4 py-2 text-sm font-bold text-primary-dark hover:bg-primary-soft disabled:opacity-50"
          >
            {leave.busy ? t("deleting") : t("button")}
          </button>
          {leave.error && <p role="alert" className="text-sm text-primary-dark">{leave.error}</p>}
        </>
      )}
    </section>
  );
}
