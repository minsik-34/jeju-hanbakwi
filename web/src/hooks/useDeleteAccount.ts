"use client";

// 회원 탈퇴: 서버에서 내 자료와 계정을 지운 뒤 이 기기의 로그인도 지웁니다. 화면 → 이 훅 → lib/api.ts → 서버
import { useCallback, useState } from "react";
import { deleteAccount } from "@/lib/api";
import { account } from "@/lib/i18n/account";
import { useT } from "@/lib/i18n/useLang";

export function useDeleteAccount(accessToken: string | null, signOut: () => Promise<void>) {
  const t = useT(account);
  const [busy, setBusy] = useState(false);
  const [done, setDone] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const remove = useCallback(async () => {
    if (!accessToken || busy) return;
    setBusy(true);
    setError(null);
    try {
      await deleteAccount(accessToken);
      setDone(true);
      // 계정이 이미 지워져 서버 로그아웃이 실패해도, 이 기기에 남은 로그인은 지워집니다.
      await signOut().catch(() => {});
    } catch (e) {
      setError(e instanceof Error ? e.message : t("failed"));
    } finally {
      setBusy(false);
    }
  }, [accessToken, busy, signOut, t]);

  return { busy, done, error, remove };
}
