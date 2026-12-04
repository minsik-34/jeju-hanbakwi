"use client";

import { useCallback, useState } from "react";
import { ApiError, sendChatMessage } from "@/lib/api";
import type { ChatTurn } from "@/lib/types";

/** onConsentRequired: 서버가 403(동의 필요)으로 답하면 부릅니다. 동의가 철회·만료된 경우입니다. */
export function useChat(accessToken: string | null, onConsentRequired?: () => void) {
  const [messages, setMessages] = useState<ChatTurn[]>([]);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);
  const [freeRemaining, setFreeRemaining] = useState<number | null>(null);
  const [requiresPersonalKey, setRequiresPersonalKey] = useState(false);

  const ask = useCallback(async (history: ChatTurn[], personalApiKey?: string) => {
    if (!accessToken) {
      setError("Google 로그인 후 상담을 이용해 주세요.");
      return;
    }
    setLoading(true);
    setError(null);
    setMessages(history);
    try {
      const response = await sendChatMessage({ messages: history }, accessToken, personalApiKey);
      setMessages([...history, { role: "assistant", content: response.answer }]);
      setFreeRemaining(response.free_remaining);
      setRequiresPersonalKey(response.free_remaining === 0);
    } catch (e) {
      setError(e instanceof Error ? e.message : "답변을 가져오지 못했어요.");
      if (e instanceof ApiError && e.status === 402) setRequiresPersonalKey(true);
      if (e instanceof ApiError && e.status === 403) onConsentRequired?.();
    } finally {
      setLoading(false);
    }
  }, [accessToken, onConsentRequired]);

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
