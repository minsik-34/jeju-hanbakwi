"use client";

// 관광지 찜 ♡. 로그인하지 않고 누르면 화면 아래에 로그인 안내를 띄웁니다.
import { Heart } from "lucide-react";
import { useState } from "react";
import { useAuth } from "@/hooks/useAuth";
import { useSpotFavorites } from "@/hooks/useSpotFavorites";
import { favorites } from "@/lib/i18n/favorites";
import { useT } from "@/lib/i18n/useLang";

export function FavoriteSpotButton({ spotId, title }: { spotId: number; title: string }) {
  const t = useT(favorites);
  const auth = useAuth();
  const fav = useSpotFavorites(auth.session?.access_token ?? null);
  const [askLogin, setAskLogin] = useState(false);
  const on = fav.keys.has(String(spotId));

  // 로그인 설정이 없는 환경(공개 키 없음)에서는 버튼을 숨깁니다.
  if (!auth.configured) return null;
  return (
    <>
      <button
        type="button"
        aria-pressed={on}
        aria-label={on ? t("remove", { name: title }) : t("add", { name: title })}
        className="shrink-0 rounded-pill border border-line bg-surface p-2 text-primary hover:bg-primary-soft"
        onClick={() => (auth.session ? void fav.toggle(spotId) : setAskLogin(true))}
      >
        <Heart size={22} fill={on ? "currentColor" : "none"} aria-hidden="true" />
      </button>
      {fav.error && (
        <p role="alert" className="text-sm text-primary">
          {fav.error}
        </p>
      )}
      {askLogin && !auth.session && (
        <div
          role="status"
          className="fixed inset-x-4 bottom-20 z-50 mx-auto flex max-w-md items-center justify-between gap-3 rounded-card border border-primary bg-surface p-4 text-sm shadow-lg md:bottom-4"
        >
          <span>{t("loginNeeded")}</span>
          <span className="flex shrink-0 items-center gap-3">
            <button
              type="button"
              className="font-semibold text-primary underline"
              onClick={() => void auth.signInWithGoogle(window.location.pathname)}
            >
              {t("goLogin")}
            </button>
            <button type="button" aria-label={t("close")} className="text-muted" onClick={() => setAskLogin(false)}>
              ✕
            </button>
          </span>
        </div>
      )}
    </>
  );
}
