"use client";

// 저장한 상담 기록: 목록 불러오기 · 저장 · 열어 보기 · 지우기. 화면 → 이 훅 → lib/api.ts → 서버
import { useCallback, useState } from "react";
import { deleteChatLog, fetchChatLog, fetchChatLogs, saveChatLog } from "@/lib/api";
import type { ChatLog, ChatTurn } from "@/lib/types";
import { useApi } from "./useApi";

export function useChatLogs(accessToken: string) {
  const list = useApi(`chat-logs:${accessToken}`, () => fetchChatLogs(accessToken));
  const [opened, setOpened] = useState<ChatLog | null>(null);
  const [busy, setBusy] = useState(false);
  const [notice, setNotice] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const { retry } = list;

  // 서버 일을 한 번에 하나씩: 바쁜 표시 · 오류 처리를 한 곳에서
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
    (messages: ChatTurn[]) =>
      run(async () => {
        await saveChatLog(accessToken, messages);
        setNotice("대화를 저장했어요.");
        retry();
      }, "대화를 저장하지 못했어요."),
    [accessToken, retry, run],
  );

  const open = useCallback(
    (id: number) => run(async () => setOpened(await fetchChatLog(accessToken, id)), "기록을 열지 못했어요."),
    [accessToken, run],
  );

  const remove = useCallback(
    (id: number) =>
      run(async () => {
        await deleteChatLog(accessToken, id);
        setOpened((current) => (current?.id === id ? null : current));
        setNotice("기록을 지웠어요.");
        retry();
      }, "기록을 지우지 못했어요."),
    [accessToken, retry, run],
  );

  return {
    logs: list.data ?? [],
    loading: list.loading,
    listError: list.error ?? null,
    reload: retry,
    opened,
    close: () => setOpened(null),
    busy,
    notice,
    error,
    save,
    open,
    remove,
  };
}
