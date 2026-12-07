"use client";

// 목록(홈 · 탐색 · 찜한 곳)의 관광지 카드에서 바로 찜하는 ♡ 를 위한 훅.
// 카드마다 서버를 부르지 않도록 화면 하나가 이 훅을 한 번만 쓰고, 카드에는 결과를 넘깁니다.
import { useState } from "react";
import { useAuth } from "./useAuth";
import { useSpotFavorites } from "./useSpotFavorites";

export function useCardFavorites() {
  const auth = useAuth();
  const fav = useSpotFavorites(auth.session?.access_token ?? null);
  const [askLogin, setAskLogin] = useState(false);

  return {
    /** 로그인 설정이 없는 환경에서는 ♡ 를 숨깁니다. */
    enabled: auth.configured,
    isOn: (spotId: number) => fav.keys.has(String(spotId)),
    /** 로그인했으면 찜을 바꾸고, 아니면 로그인 안내를 띄웁니다. */
    toggle: (spotId: number) => (auth.session ? void fav.toggle(spotId) : setAskLogin(true)),
    showLogin: askLogin && !auth.session,
    closeLogin: () => setAskLogin(false),
    signIn: () => void auth.signInWithGoogle(window.location.pathname + window.location.search),
    error: fav.error,
  };
}

export type CardFavorites = ReturnType<typeof useCardFavorites>;
