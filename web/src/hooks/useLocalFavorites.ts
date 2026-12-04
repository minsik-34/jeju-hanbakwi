"use client";

// 술 · 특산품 찜. 로그인하지 않았으면(accessToken 이 없으면) 서버를 부르지 않습니다.
// 누르면 화면을 먼저 바꾸고, 서버가 실패하면 되돌립니다.
import { useCallback, useState } from "react";
import { addLocalFavorite, fetchLocalFavorites, removeLocalFavorite } from "@/lib/api";
import { local } from "@/lib/i18n/local";
import { useT } from "@/lib/i18n/useLang";
import { favoriteKeys, toggleKey } from "@/lib/local";
import type { LocalFavoriteList, LocalItemType } from "@/lib/types";
import { useApi } from "./useApi";

const EMPTY: LocalFavoriteList = { items: [] };

export function useLocalFavorites(accessToken: string | null) {
  const t = useT(local);
  const fetched = useApi(`local-favorites:${accessToken ?? "-"}`, () =>
    accessToken ? fetchLocalFavorites(accessToken) : Promise.resolve(EMPTY),
  );
  // 누른 뒤의 상태. 서버에서 다시 불러오기 전까지 이 값을 씁니다.
  const [changed, setChanged] = useState<Set<string> | null>(null);
  const [error, setError] = useState<string | null>(null);
  const keys = changed ?? favoriteKeys(fetched.data?.items ?? []);

  const toggle = useCallback(
    async (type: LocalItemType, id: string) => {
      if (!accessToken) return;
      const key = `${type}:${id}`;
      const before = keys;
      setChanged(toggleKey(before, key));
      setError(null);
      try {
        if (before.has(key)) await removeLocalFavorite(accessToken, type, id);
        else await addLocalFavorite(accessToken, type, id);
      } catch (e) {
        setChanged(before);
        setError(e instanceof Error ? e.message : t("favFailed"));
      }
    },
    [accessToken, keys, t],
  );

  return { keys, count: keys.size, error: error ?? fetched.error ?? null, toggle };
}
