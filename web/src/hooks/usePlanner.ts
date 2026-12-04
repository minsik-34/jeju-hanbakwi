"use client";

import { useCallback, useState } from "react";
import { createPlan } from "@/lib/api";
import { langHint, translate } from "@/lib/i18n/core";
import { planner } from "@/lib/i18n/planner";
import { useLang } from "@/lib/i18n/useLang";
import type { PlanRequest, PlanResponse } from "@/lib/types";

export function usePlanner() {
  const lang = useLang();
  const [result, setResult] = useState<PlanResponse | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  const submit = useCallback(async (request: PlanRequest) => {
    setLoading(true);
    setError(null);
    try {
      // 선택한 언어로 답을 받도록 서버로 가는 글 뒤에만 언어 지시를 붙입니다(한국어면 빈 글자).
      setResult(await createPlan({ ...request, message: request.message + langHint(lang) }));
    } catch (e) {
      setResult(null);
      setError(e instanceof Error ? e.message : translate(planner, lang, "planFailed"));
    } finally {
      setLoading(false);
    }
  }, [lang]);

  return { result, error, loading, submit };
}
