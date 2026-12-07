"use client";

// 관광지 찜. 로그인하지 않았으면(accessToken 이 없으면) 서버를 부르지 않습니다.
// 누르면 화면을 먼저 바꾸고, 서버가 실패하면 되돌립니다.
import { useCallback, useMemo, useState } from "react";
import { addSpotFavorite, fetchSpotFavorites, removeSpotFavorite } from "@/lib/api";
import { favorites } from "@/lib/i18n/favorites";
import { useT } from "@/lib/i18n/useLang";
import { toggleKey } from "@/lib/local";
import type { Spot } from "@/lib/types";
import { useApi } from "./useApi";

export function useSpotFavorites(accessToken: string | null) {
  const t = useT(favorites);
  const fetched = useApi(`spot-favorites:${accessToken ?? "-"}`, () =>
    accessToken ? fetchSpotFavorites(accessToken) : Promise.resolve([] as Spot[]),
  );
  // 누른 뒤의 상태(관광지 번호 글자 모음). 서버에서 다시 불러오기 전까지 이 값을 씁니다.
  const [changed, setChanged] = useState<Set<string> | null>(null);
  const [error, setError] = useState<string | null>(null);
  const keys = useMemo(() => changed ?? new Set((fetched.data ?? []).map((s) => String(s.id))), [changed, fetched.data]);

  const toggle = useCallback(
    async (spotId: number) => {
      if (!accessToken) return;
      const key = String(spotId);
      const before = keys;
      setChanged(toggleKey(before, key));
      setError(null);
      try {
        if (before.has(key)) await removeSpotFavorite(accessToken, spotId);
        else await addSpotFavorite(accessToken, spotId);
      } catch (e) {
        setChanged(before);
        setError(e instanceof Error ? e.message : t("failed"));
      }
    },
    [accessToken, keys, t],
  );

  return {
    keys,
    /** 서버가 준 찜 목록(최근 순). 이 화면에서 뺀 것은 keys 로 걸러 보여 줍니다. */
    spots: (fetched.data ?? []).filter((s) => keys.has(String(s.id))),
    loading: fetched.loading,
    error: error ?? fetched.error ?? null,
    retry: fetched.retry,
    toggle,
  };
}
