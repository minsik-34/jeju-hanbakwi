"use client";

// 관광지 불러오기. 화면 → 이 훅 → lib/api.ts → 서버
import { useCallback, useState } from "react";
import { fetchAllSpots, fetchSpot, fetchSpotPage } from "@/lib/api";
import { buildQuery } from "@/lib/format";
import type { Spot, SpotFilters } from "@/lib/types";
import { useApi } from "./useApi";

export const PAGE_SIZE = 20;

export const useSpot = (id: string) => useApi(`spot:${id}`, () => fetchSpot(id));

/** 홈처럼 맨 앞 몇 곳만 필요할 때. 서버가 주제 장소를 먼저 줍니다. */
export const useFirstSpots = (limit: number) => useApi(`spots:first:${limit}`, () => fetchSpotPage({ limit }));

type More = { key: string; items: Spot[]; next: string | null; busy: boolean; error?: string };

/**
 * 탐색: 서버가 검색 · 거르기를 하고, 첫 쪽만 받은 뒤 loadMore 로 커서를 따라 이어 받습니다.
 * all 이 true 면(지도) 조건에 맞는 곳을 모두 받아 오므로 더 보기가 없습니다.
 * 조건이 바뀌면 key 가 바뀌어 처음부터 다시 받고, 늦게 도착한 옛 응답은 버립니다.
 */
export function useSpotSearch(filters: SpotFilters, all: boolean) {
  const key = `spots:${all ? "all" : "page"}${buildQuery(filters)}`;
  const first = useApi(key, () => (all ? fetchAllSpots(filters) : fetchSpotPage({ ...filters, limit: PAGE_SIZE })));
  const [more, setMore] = useState<More | null>(null);

  const mine = more?.key === key ? more : null;
  const next = first.data ? (mine ? mine.next : first.data.next_cursor) : null;
  const items = first.data ? [...first.data.items, ...(mine?.items ?? [])] : [];

  const loadMore = useCallback(() => {
    if (!next || mine?.busy) return;
    const base = mine?.items ?? [];
    setMore({ key, items: base, next, busy: true });
    fetchSpotPage({ ...filters, cursor: next, limit: PAGE_SIZE })
      .then((page) =>
        setMore((prev) => (prev?.key === key ? { key, items: [...prev.items, ...page.items], next: page.next_cursor, busy: false } : prev)),
      )
      .catch((e: unknown) => {
        const error = e instanceof Error ? e.message : "알 수 없는 오류가 났어요.";
        setMore((prev) => (prev?.key === key ? { ...prev, busy: false, error } : prev));
      });
    // filters 는 key 에 이미 들어 있어(같은 조건이면 같은 key) 따로 넣지 않습니다.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [key, next, mine]);

  return {
    items,
    total: first.data?.total ?? 0,
    loading: first.loading,
    error: first.error,
    retry: first.retry,
    hasMore: next !== null,
    loadMore,
    loadingMore: mine?.busy ?? false,
    moreError: mine?.error,
  };
}
