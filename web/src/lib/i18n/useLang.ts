"use client";

// 선택한 언어를 브라우저(localStorage)에 기억하고, 바뀌면 화면들이 함께 다시 그려지게 합니다.
// 서버가 먼저 그릴 때는 한국어이므로, 처음 한 번만 한국어로 그린 뒤 저장된 언어로 바뀝니다(hydration 오류 방지).
import { useCallback, useSyncExternalStore } from "react";
import { DEFAULT_LANG, isLang, LANG_STORAGE_KEY, translate, type Dict, type Lang } from "./core";

const listeners = new Set<() => void>();

function subscribe(callback: () => void) {
  listeners.add(callback);
  window.addEventListener("storage", callback); // 다른 탭에서 바꿔도 따라가기
  return () => {
    listeners.delete(callback);
    window.removeEventListener("storage", callback);
  };
}

function getSnapshot(): Lang {
  try {
    const saved = localStorage.getItem(LANG_STORAGE_KEY);
    return isLang(saved) ? saved : DEFAULT_LANG;
  } catch {
    return DEFAULT_LANG; // 저장소를 못 쓰는 환경(사생활 보호 모드 등)
  }
}

const getServerSnapshot = (): Lang => DEFAULT_LANG;

export function setLang(lang: Lang) {
  try {
    localStorage.setItem(LANG_STORAGE_KEY, lang);
  } catch {
    // 저장은 못 해도 이번 방문 동안은 바뀌어야 하므로 아래에서 알립니다.
  }
  listeners.forEach((fn) => fn());
}

export function useLang(): Lang {
  return useSyncExternalStore(subscribe, getSnapshot, getServerSnapshot);
}

/** 화면에서 문구 쓰기: const t = useT(dict); t("키") 또는 t("키", { n: 3 }) */
export function useT<K extends string>(dict: Dict<K>) {
  const lang = useLang();
  return useCallback((key: K, params?: Record<string, string | number>) => translate(dict, lang, key, params), [dict, lang]);
}
