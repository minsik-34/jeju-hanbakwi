"use client";

// 서버에서 불러오기 + 불러오는 중 · 오류 · 다시 시도 상태를 한 곳에서 다룹니다.
// 화면은 이 훅만 쓰고 fetch 를 직접 부르지 않습니다.
import { useCallback, useEffect, useState } from "react";

type Result<T> = { key: string; data?: T; error?: string };

/**
 * key 가 바뀌면 다시 불러옵니다. (예: 고른 달이 바뀌면 key 도 바뀜)
 * 받은 결과에 어느 key 의 것인지 적어 두고, 지금 key 와 다르면 "불러오는 중"으로 봅니다.
 * → 늦게 도착한 옛 응답이 새 화면을 덮지 않습니다.
 */
export function useApi<T>(key: string, load: () => Promise<T>) {
  const [attempt, setAttempt] = useState(0);
  const [result, setResult] = useState<Result<T> | null>(null);
  const fullKey = `${key}#${attempt}`;

  useEffect(() => {
    let cancelled = false;
    load()
      .then((data) => !cancelled && setResult({ key: fullKey, data }))
      .catch((e: unknown) => {
        const message = e instanceof Error ? e.message : "알 수 없는 오류가 났어요.";
        if (!cancelled) setResult({ key: fullKey, error: message });
      });
    return () => {
      cancelled = true;
    };
    // load 는 화면이 그릴 때마다 새로 만들어지므로, key 로만 다시 부를지 정합니다.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [fullKey]);

  const retry = useCallback(() => setAttempt((n) => n + 1), []);
  const current = result?.key === fullKey ? result : null;
  return { data: current?.data, error: current?.error, loading: current === null, retry };
}
