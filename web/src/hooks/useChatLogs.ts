"use client";

// 저장한 상담 기록: 목록 불러오기 · 저장 · 열어 보기 · 지우기. 화면 → 이 훅 → lib/api.ts → 서버
import { useCallback, useState } from "react";
import { deleteChatLog, fetchChatLog, fetchChatLogs, saveChatLog } from "@/lib/api";
import { chat } from "@/lib/i18n/chat";
import { translate } from "@/lib/i18n/core";
import { useLang } from "@/lib/i18n/useLang";
import type { ChatLog, ChatTurn } from "@/lib/types";
import { useApi } from "./useApi";

export function useChatLogs(accessToken: string) {
  const lang = useLang();
  const tr = useCallback((key: keyof typeof chat.ko) => translate(chat, lang, key), [lang]);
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
        setNotice(tr("saved"));
        retry();
      }, tr("saveFailed")),
    [accessToken, retry, run, tr],
  );

  const open = useCallback(
    (id: number) => run(async () => setOpened(await fetchChatLog(accessToken, id)), tr("openFailed")),
    [accessToken, run, tr],
  );

  const remove = useCallback(
    (id: number) =>
      run(async () => {
        await deleteChatLog(accessToken, id);
        setOpened((current) => (current?.id === id ? null : current));
        setNotice(tr("deleted"));
        retry();
      }, tr("deleteFailed")),
    [accessToken, retry, run, tr],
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
