"use client";

// 관리자 AI: 말 → 미리보기(plan, DB 안 바뀜) → 사람이 확인 → 반영(apply).
// 화면 → 이 훅 → lib/api.ts → 서버. 반영이 끝나면 onApplied 로 목록을 새로 받게 알립니다.
import { useCallback, useState } from "react";
import { applyAdminAi, planAdminAi } from "@/lib/api";
import { applicableActions } from "@/lib/admin";
import type { AdminAiPlan, AdminApplyResult } from "@/lib/types";

export function useAdminAi(accessToken: string, onApplied: () => void) {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [plan, setPlan] = useState<AdminAiPlan | null>(null);
  const [results, setResults] = useState<AdminApplyResult[] | null>(null);

  const ask = useCallback(
    async (text: string) => {
      if (busy) return; // 두 번 눌러도 한 번만 보냄
      setBusy(true);
      setError(null);
      setResults(null);
      setPlan(null);
      try {
        setPlan(await planAdminAi(accessToken, text));
      } catch (e) {
        setError(e instanceof Error ? e.message : "AI 에게 시키지 못했어요.");
      } finally {
        setBusy(false);
      }
    },
    [accessToken, busy],
  );

  const apply = useCallback(async () => {
    if (!plan || busy) return;
    const actions = applicableActions(plan.actions);
    if (actions.length === 0) return;
    setBusy(true);
    setError(null);
    try {
      const done = await applyAdminAi(accessToken, actions);
      setResults(done.results);
      setPlan(null);
      onApplied();
    } catch (e) {
      setError(e instanceof Error ? e.message : "반영하지 못했어요.");
    } finally {
      setBusy(false);
    }
  }, [accessToken, busy, onApplied, plan]);

  const cancel = useCallback(() => {
    setPlan(null);
    setResults(null);
    setError(null);
  }, []);

  return { busy, error, plan, results, ask, apply, cancel };
}
