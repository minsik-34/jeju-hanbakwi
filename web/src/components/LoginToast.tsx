"use client";

// 로그인 전에 찜을 누르면 화면 아래에 떠 있는 안내. 하단 탭(좁은 화면) 위에 뜨도록 간격을 둡니다.
import type { CardFavorites } from "@/hooks/useCardFavorites";
import { favorites } from "@/lib/i18n/favorites";
import { useT } from "@/lib/i18n/useLang";

export function LoginToast({ onLogin, onClose }: { onLogin: () => void; onClose: () => void }) {
  const t = useT(favorites);
  return (
    <div
      role="status"
      className="fixed inset-x-4 bottom-20 z-50 mx-auto flex max-w-md items-center justify-between gap-3 rounded-card border border-primary bg-surface p-4 text-sm shadow-lg md:bottom-4"
    >
      <span>{t("loginNeeded")}</span>
      <span className="flex shrink-0 items-center gap-3">
        <button type="button" className="font-semibold text-primary underline" onClick={onLogin}>
          {t("goLogin")}
        </button>
        <button type="button" aria-label={t("close")} className="text-muted" onClick={onClose}>
          ✕
        </button>
      </span>
    </div>
  );
}

/** 카드 목록이 있는 화면에 한 번 두는 안내 + 오류 글. */
export function CardFavoritesNotice({ fav }: { fav: CardFavorites }) {
  return (
    <>
      {fav.error && (
        <p role="alert" className="text-center text-sm text-primary">
          {fav.error}
        </p>
      )}
      {fav.showLogin && <LoginToast onLogin={fav.signIn} onClose={fav.closeLogin} />}
    </>
  );
}
