"use client";

import { useCallback, useState } from "react";
import { createPlan } from "@/lib/api";
import type { PlanRequest, PlanResponse } from "@/lib/types";

export function usePlanner() {
  const [result, setResult] = useState<PlanResponse | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  const submit = useCallback(async (request: PlanRequest) => {
    setLoading(true);
    setError(null);
    try {
      setResult(await createPlan(request));
    } catch (e) {
      setResult(null);
      setError(e instanceof Error ? e.message : "일정을 만들지 못했어요.");
    } finally {
      setLoading(false);
    }
  }, []);

  return { result, error, loading, submit };
}
