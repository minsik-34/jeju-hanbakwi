"use client";

// 저장한 일정: 목록 · 저장 · 지우기. 화면 → 이 훅 → lib/api.ts → 서버
// 로그인하지 않았으면(accessToken 이 없으면) 서버를 부르지 않습니다.
import { useCallback, useState } from "react";
import { deleteTrip, fetchTrips, saveTrip } from "@/lib/api";
import { trips } from "@/lib/i18n/trips";
import { useT } from "@/lib/i18n/useLang";
import type { ItineraryDay, Trip } from "@/lib/types";
import { useApi } from "./useApi";

export function useTrips(accessToken: string | null) {
  const t = useT(trips);
  const list = useApi(`trips:${accessToken ?? "-"}`, () =>
    accessToken ? fetchTrips(accessToken) : Promise.resolve([] as Trip[]),
  );
  const [busy, setBusy] = useState(false);
  const [notice, setNotice] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  // 방금 저장한 일정의 번호. 같은 결과를 두 번 저장하지 않게 버튼을 바꾸는 데 씁니다.
  const [savedId, setSavedId] = useState<number | null>(null);
  const { retry } = list;

  const run = useCallback(async (work: () => Promise<void>, failMessage: string) => {
    setBusy(true);
    setError(null);
    setNotice(null);
    try {
      await work();
    } catch (e) {
      setError(e instanceof Error ? e.message : failMessage);
    } finally {
      setBusy(false);
    }
  }, []);

  const save = useCallback(
    (title: string, itinerary: ItineraryDay[]) =>
      run(async () => {
        if (!accessToken) return;
        const trip = await saveTrip(accessToken, title, itinerary);
        setSavedId(trip.id);
        setNotice(t("saved"));
        retry();
      }, t("failed")),
    [accessToken, retry, run, t],
  );

  const remove = useCallback(
    (id: number) =>
      run(async () => {
        if (!accessToken) return;
        await deleteTrip(accessToken, id);
        setNotice(t("removed"));
        retry();
      }, t("removeFailed")),
    [accessToken, retry, run, t],
  );

  return {
    trips: list.data ?? [],
    loading: list.loading,
    listError: list.error ?? null,
    reload: retry,
    busy,
    notice,
    error,
    savedId,
    resetSaved: () => {
      setSavedId(null);
      setNotice(null);
      setError(null);
    },
    save,
    remove,
  };
}
