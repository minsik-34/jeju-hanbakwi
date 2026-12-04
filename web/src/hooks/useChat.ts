"use client";

import { useCallback, useState } from "react";
import { ApiError, sendChatMessage } from "@/lib/api";
import { chat } from "@/lib/i18n/chat";
import { langHint, translate } from "@/lib/i18n/core";
import { useLang } from "@/lib/i18n/useLang";
import type { ChatTurn } from "@/lib/types";

/** onConsentRequired: 서버가 403(동의 필요)으로 답하면 부릅니다. 동의가 철회·만료된 경우입니다. */
export function useChat(accessToken: string | null, onConsentRequired?: () => void) {
  const lang = useLang();
  const [messages, setMessages] = useState<ChatTurn[]>([]);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);
  const [freeRemaining, setFreeRemaining] = useState<number | null>(null);
  const [requiresPersonalKey, setRequiresPersonalKey] = useState(false);

  const ask = useCallback(async (history: ChatTurn[], personalApiKey?: string) => {
    if (!accessToken) {
      setError(translate(chat, lang, "loginRequired"));
      return;
    }
    setLoading(true);
    setError(null);
    setMessages(history);
    try {
      // 언어 지시는 서버로 보내는 마지막 질문에만 붙입니다. 화면 · 저장되는 messages 에는 넣지 않습니다.
      const hint = langHint(lang);
      const payload = hint
        ? history.map((turn, i) => (i === history.length - 1 && turn.role === "user" ? { ...turn, content: turn.content + hint } : turn))
        : history;
      const response = await sendChatMessage({ messages: payload }, accessToken, personalApiKey);
      setMessages([...history, { role: "assistant", content: response.answer }]);
      setFreeRemaining(response.free_remaining);
      setRequiresPersonalKey(response.free_remaining === 0);
    } catch (e) {
      setError(e instanceof Error ? e.message : translate(chat, lang, "answerFailed"));
      if (e instanceof ApiError && e.status === 402) setRequiresPersonalKey(true);
      if (e instanceof ApiError && e.status === 403) onConsentRequired?.();
    } finally {
      setLoading(false);
    }
  }, [accessToken, onConsentRequired, lang]);

  const send = useCallback(async (content: string, personalApiKey?: string) => {
      const history = [...messages, { role: "user" as const, content: content.trim() }].slice(-10);
      await ask(history, personalApiKey);
    }, [ask, messages]);

  const retry = useCallback(async (personalApiKey?: string) => {
    if (messages.length > 0 && messages[messages.length - 1].role === "user") {
      await ask(messages.slice(-10), personalApiKey);
    }
  }, [ask, messages]);

  return { messages, error, loading, freeRemaining, requiresPersonalKey, send, retry };
}
