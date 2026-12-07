"use client";

// 찜한 관광지 모아 보기. 로그인해야 볼 수 있습니다.
import Link from "next/link";
import { SpotCard } from "@/components/SpotCard";
import { Empty, ErrorState, Loading } from "@/components/States";
import { useAuth } from "@/hooks/useAuth";
import type { CardFavorites } from "@/hooks/useCardFavorites";
import { useSpotFavorites } from "@/hooks/useSpotFavorites";
import { favorites } from "@/lib/i18n/favorites";
import { useT } from "@/lib/i18n/useLang";

export default function FavoritesPage() {
  const t = useT(favorites);
  const auth = useAuth();
  const fav = useSpotFavorites(auth.session?.access_token ?? null);
  // 이 화면의 카드 ♡ 는 위의 fav 와 같은 상태를 써야(빼면 목록에서 사라짐) 하므로 직접 이어 줍니다.
  const cardFavorites: CardFavorites = {
    enabled: true,
    isOn: (id) => fav.keys.has(String(id)),
    toggle: (id) => void fav.toggle(id),
    showLogin: false,
    closeLogin: () => {},
    signIn: () => {},
    error: null,
  };

  if (!auth.ready) return <Loading />;
  if (!auth.session) {
    return (
      <div className="flex flex-col items-center gap-3 py-16 text-center">
        <p className="font-semibold">{t("loginNeeded")}</p>
        {auth.configured && (
          <button type="button" className="font-semibold text-primary underline" onClick={() => void auth.signInWithGoogle("/favorites")}>
            {t("goLogin")}
          </button>
        )}
      </div>
    );
  }
  return (
    <div className="space-y-6">
      <h1 className="text-2xl font-extrabold">
        {t("pageTitle")}{" "}
        {!fav.loading && !fav.error && <span className="text-base font-normal text-muted">{t("count", { n: fav.spots.length })}</span>}
      </h1>
      {fav.loading ? (
        <Loading />
      ) : fav.error ? (
        <ErrorState message={fav.error} onRetry={fav.retry} />
      ) : fav.spots.length === 0 ? (
        <Empty title={t("empty")} hint={t("emptyHint")} />
      ) : (
        <>
          <Link
            href="/planner?favorites=1"
            className="inline-flex items-center gap-2 rounded-pill bg-primary px-5 py-2.5 text-sm font-bold text-white hover:bg-primary-dark"
          >
            {t("planWithFavorites")}
          </Link>
          <div className="grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
            {fav.spots.map((spot) => (
              <SpotCard key={spot.id} spot={spot} favorites={cardFavorites} />
            ))}
          </div>
        </>
      )}
    </div>
  );
}
