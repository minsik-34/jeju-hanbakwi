"use client";

// 관광지 후기: 목록(커서로 더 보기) · 내 후기 · 쓰기/고치기/지우기.
// 쓰거나 지우면 version 을 올려 목록과 내 후기를 서버에서 다시 받습니다.
// 로그인하지 않았으면(accessToken 이 없으면) 내 후기는 서버를 부르지 않습니다.
import { useCallback, useState } from "react";
import { deleteReview, fetchMyReview, fetchReviews, saveReview } from "@/lib/api";
import type { Review } from "@/lib/types";
import { useApi } from "./useApi";

type More = { key: string; items: Review[]; next: string | null; busy: boolean; error?: string };

const messageOf = (e: unknown) => (e instanceof Error ? e.message : "알 수 없는 오류가 났어요.");

export function useReviews(spotId: string, accessToken: string | null) {
  const [version, setVersion] = useState(0);
  const key = `reviews:${spotId}#${version}`;
  const first = useApi(key, () => fetchReviews(spotId));
  const mine = useApi(`my-review:${spotId}:${accessToken ?? "-"}#${version}`, () =>
    accessToken ? fetchMyReview(accessToken, spotId) : Promise.resolve(null),
  );
  const [more, setMore] = useState<More | null>(null);
  const [saving, setSaving] = useState(false);
  const [saveError, setSaveError] = useState<string | null>(null);

  const extra = more?.key === key ? more : null;
  const next = first.data ? (extra ? extra.next : first.data.next_cursor) : null;
  const items = first.data ? [...first.data.items, ...(extra?.items ?? [])] : [];

  const loadMore = useCallback(() => {
    if (!next || extra?.busy) return;
    const base = extra?.items ?? [];
    setMore({ key, items: base, next, busy: true });
    fetchReviews(spotId, next)
      .then((page) =>
        setMore((prev) =>
          prev?.key === key ? { key, items: [...prev.items, ...page.items], next: page.next_cursor, busy: false } : prev,
        ),
      )
      .catch((e: unknown) => setMore((prev) => (prev?.key === key ? { ...prev, busy: false, error: messageOf(e) } : prev)));
  }, [key, next, extra, spotId]);

  /** 쓰기 · 고치기 · 지우기가 끝나면 목록을 다시 받습니다. 실패하면 saveError 에 이유가 남습니다. */
  const run = useCallback(
    async (work: (token: string) => Promise<unknown>) => {
      if (!accessToken) return false;
      setSaving(true);
      setSaveError(null);
      try {
        await work(accessToken);
        setVersion((v) => v + 1);
        return true;
      } catch (e) {
        setSaveError(messageOf(e));
        return false;
      } finally {
        setSaving(false);
      }
    },
    [accessToken],
  );

  const save = useCallback(
    (rating: number, body: string) => run((token) => saveReview(token, spotId, rating, body.trim())),
    [run, spotId],
  );
  const remove = useCallback(() => run((token) => deleteReview(token, spotId)), [run, spotId]);

  return {
    items,
    total: first.data?.total ?? 0,
    average: first.data?.average ?? null,
    loading: first.loading,
    error: first.error,
    retry: first.retry,
    hasMore: next !== null,
    loadMore,
    loadingMore: extra?.busy ?? false,
    moreError: extra?.error,
    mine: mine.data ?? null,
    mineLoading: mine.loading,
    save,
    remove,
    saving,
    saveError,
  };
}
