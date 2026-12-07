"use client";

// 관리자 화면: 관리자 확인 · 목록(검색 + 커서) · 만들기 / 고치기 / 숨기기 / 정지.
// 화면 → 이 훅 → lib/api.ts → 서버. 서버가 관리자인지 다시 확인하므로 화면은 보기 좋게 막기만 합니다.
import { useCallback, useState } from "react";
import {
  createAdminItem,
  fetchAdminMe,
  fetchAdminPage,
  setAdminHidden,
  setSpotTheme,
  setUserSuspension,
  updateAdminItem,
} from "@/lib/api";
import { hasLocalTheme } from "@/lib/admin";
import type { AdminItem, AdminKind, AdminQuery } from "@/lib/types";
import { useApi } from "./useApi";

const PAGE = 20;

export const useAdminMe = (accessToken: string) => useApi(`admin-me:${accessToken}`, () => fetchAdminMe(accessToken));

type More = { key: string; items: AdminItem[]; next: string | null; busy: boolean; error?: string };

/** 한 종류의 목록. q · flag(숨김 / 정지 거르기) 가 바뀌거나 refresh 하면 처음부터 다시 받습니다. */
export function useAdminList(accessToken: string, kind: AdminKind, q: string, flag: boolean | undefined) {
  const [version, setVersion] = useState(0);
  const key = `admin:${kind}:${q}:${String(flag)}:${version}:${accessToken}`;
  const query = useCallback(
    (cursor?: string): AdminQuery => ({
      q,
      cursor,
      limit: PAGE,
      ...(kind === "users" ? { suspended: flag } : { hidden: flag }),
    }),
    [q, flag, kind],
  );
  const first = useApi(key, () => fetchAdminPage(accessToken, kind, query()));
  const [more, setMore] = useState<More | null>(null);

  const mine = more?.key === key ? more : null;
  const next = first.data ? (mine ? mine.next : first.data.next_cursor) : null;
  const items = first.data ? [...first.data.items, ...(mine?.items ?? [])] : [];

  const loadMore = useCallback(() => {
    if (!next || mine?.busy) return;
    setMore({ key, items: mine?.items ?? [], next, busy: true });
    fetchAdminPage(accessToken, kind, query(next))
      .then((page) =>
        setMore((prev) => (prev?.key === key ? { key, items: [...prev.items, ...page.items], next: page.next_cursor, busy: false } : prev)),
      )
      .catch((e: unknown) => {
        const error = e instanceof Error ? e.message : "알 수 없는 오류가 났어요.";
        setMore((prev) => (prev?.key === key ? { ...prev, busy: false, error } : prev));
      });
  }, [accessToken, key, kind, mine, next, query]);

  return {
    items,
    total: first.data?.total ?? 0,
    loading: first.loading,
    error: first.error,
    retry: first.retry,
    refresh: () => setVersion((v) => v + 1),
    hasMore: next !== null,
    loadMore,
    loadingMore: mine?.busy ?? false,
    moreError: mine?.error,
  };
}

/** 쓰기 일들. 한 번에 하나씩, 바쁜 표시 · 성공 / 오류 글을 한 곳에서 다룹니다. */
export function useAdminActions(accessToken: string, kind: AdminKind, onChanged: () => void) {
  const [busy, setBusy] = useState(false);
  const [notice, setNotice] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const run = useCallback(
    async (work: () => Promise<unknown>, done: string): Promise<boolean> => {
      setBusy(true);
      setError(null);
      setNotice(null);
      try {
        await work();
        setNotice(done);
        onChanged();
        return true;
      } catch (e) {
        setError(e instanceof Error ? e.message : "저장하지 못했어요.");
        return false;
      } finally {
        setBusy(false);
      }
    },
    [onChanged],
  );

  return {
    busy,
    notice,
    error,
    clear: () => {
      setNotice(null);
      setError(null);
    },
    /** id 가 없으면 새로 만들고, 있으면 고칩니다. 성공하면 true. */
    save: (id: string | number | null, payload: unknown) =>
      run(() => (id === null ? createAdminItem(accessToken, kind, payload) : updateAdminItem(accessToken, kind, id, payload)), id === null ? "만들었어요." : "저장했어요."),
    toggleHidden: (item: AdminItem) =>
      run(() => setAdminHidden(accessToken, kind, item.id, !item.hidden), item.hidden ? "다시 보이게 했어요." : "숨겼어요."),
    toggleTheme: (item: AdminItem) =>
      run(() => setSpotTheme(accessToken, item.id, !hasLocalTheme(item)), hasLocalTheme(item) ? "주제 태그를 껐어요." : "주제 태그를 켰어요."),
    toggleSuspend: (item: AdminItem, reason: string) =>
      run(() => setUserSuspension(accessToken, String(item.id), !item.suspended, reason), item.suspended ? "정지를 풀었어요." : "정지했어요."),
  };
}
