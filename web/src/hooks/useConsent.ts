"use client";

import { useCallback, useState } from "react";
import { ApiError, agreeConsent, fetchConsent, withdrawConsent } from "@/lib/api";
import { consent } from "@/lib/i18n/consent";
import { translate } from "@/lib/i18n/core";
import { useLang } from "@/lib/i18n/useLang";
import type { ConsentStatus } from "@/lib/types";
import { useApi } from "./useApi";

/** 로그인한 사용자의 개인정보 동의 상태를 불러오고, 동의 · 철회를 서버에 보냅니다. */
export function useConsent(accessToken: string) {
  const lang = useLang();
  const fetched = useApi(`consent:${accessToken}`, () => fetchConsent(accessToken));
  // 동의 · 철회한 뒤의 상태. 서버에서 다시 불러오기 전까지 이 값을 씁니다.
  const [changed, setChanged] = useState<ConsentStatus | null>(null);
  const [saving, setSaving] = useState(false);
  const [actionError, setActionError] = useState<string | null>(null);
  const status = changed ?? fetched.data ?? null;
  const { retry } = fetched;

  const reload = useCallback(() => {
    setChanged(null);
    setActionError(null);
    retry();
  }, [retry]);

  const agree = useCallback(async () => {
    if (!status) return;
    setSaving(true);
    setActionError(null);
    try {
      setChanged(await agreeConsent(accessToken, status.version));
    } catch (e) {
      setActionError(e instanceof Error ? e.message : translate(consent, lang, "agreeFailed"));
      // 409 = 동의서가 바뀜. 새 버전을 다시 불러와 보여 줍니다.
      if (e instanceof ApiError && e.status === 409) {
        setChanged(null);
        retry();
      }
    } finally {
      setSaving(false);
    }
  }, [accessToken, retry, status, lang]);

  const withdraw = useCallback(async () => {
    if (!status) return;
    setSaving(true);
    setActionError(null);
    try {
      await withdrawConsent(accessToken);
      setChanged({ ...status, agreed: false, agreed_at: null });
    } catch (e) {
      setActionError(e instanceof Error ? e.message : translate(consent, lang, "withdrawFailed"));
    } finally {
      setSaving(false);
    }
  }, [accessToken, status, lang]);

  return {
    status,
    loading: fetched.loading && !changed,
    saving,
    error: actionError ?? fetched.error ?? null,
    reload,
    agree,
    withdraw,
  };
}
