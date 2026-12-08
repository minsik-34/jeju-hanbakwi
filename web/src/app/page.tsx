"use client";

// 홈: 인사 + 검색바 → 테마 칩 → "지금 가기 좋은 곳"
import { useRouter } from "next/navigation";
import { useRef } from "react";
import { SearchBar } from "@/components/SearchBar";
import { CardFavoritesNotice } from "@/components/LoginToast";
import { SpotCard } from "@/components/SpotCard";
import { ErrorState, Loading } from "@/components/States";
import { ThemeChips } from "@/components/ThemeChips";
import { useCardFavorites } from "@/hooks/useCardFavorites";
import { useFirstSpots } from "@/hooks/useSpots";
import { useWeather } from "@/hooks/useWeather";
import { useDrinks, useProducts, useSeason } from "@/hooks/useLocal";
import { home } from "@/lib/i18n/home";
import { useT } from "@/lib/i18n/useLang";
import { buildQuery } from "@/lib/format";
import { currentMonth } from "@/lib/local";
import { bestPairs } from "@/lib/pairing";
import { THEMES } from "@/lib/spots";
import { WeatherBanner } from "@/components/WeatherBanner";
import Link from "next/link";
import { ArrowDown, ArrowRight, ChevronLeft, ChevronRight, Compass, MapPin, Sparkles } from "lucide-react";

export default function HomePage() {
  const cardFavorites = useCardFavorites();
  const router = useRouter();
  const t = useT(home);
  const month = currentMonth();
  // 서버가 주제 장소를 먼저 주므로 첫 6건만 받습니다
  const { data, error, loading, retry } = useFirstSpots(6);
  const weather = useWeather();
  const season = useSeason(month);
  // 이달의 추천 술: 제철 특산품과 어울리는 술(최대 3개). 덤 정보라서 불러오는 중 · 오류 · 없음이면 이 부분만 숨깁니다.
  const products = useProducts();
  const drinks = useDrinks();
  const pairs = bestPairs(products.data?.items ?? [], drinks.data?.items ?? [], month, 3);
  const recommended = data?.items ?? [];
  const recommendedRef = useRef<HTMLDivElement>(null);

  function scrollRecommended(direction: -1 | 1) {
    const carousel = recommendedRef.current;
    if (!carousel) return;
    carousel.scrollBy({ left: direction * carousel.clientWidth * 0.8, behavior: "smooth" });
  }

  return (
    <div className="space-y-10">
      <section className="relative isolate overflow-hidden rounded-[28px] border border-primary-line/70 bg-gradient-to-br from-primary-soft via-sand to-surface p-6 shadow-sm sm:p-10">
        <div aria-hidden="true" className="pointer-events-none absolute -right-10 -top-16 size-64 rounded-full border-[32px] border-white/35 sm:right-6 sm:top-1/2 sm:size-72 sm:-translate-y-1/2" />
        <div aria-hidden="true" className="pointer-events-none absolute right-8 top-8 hidden size-16 items-center justify-center rounded-full bg-white/70 text-primary shadow-sm sm:flex">
          <Compass size={30} strokeWidth={1.5} />
        </div>
        <div className="relative max-w-2xl space-y-5">
          <p className="inline-flex items-center gap-2 rounded-pill border border-primary-line bg-white/70 px-3 py-1 text-xs font-bold tracking-wide text-primary-dark">
            <MapPin size={14} aria-hidden="true" /> JEJU ISLAND GUIDE
          </p>
          <div className="space-y-2">
            {/* 한국어 인사말이 휴대폰 ~ 데스크톱 모두 한 줄에 들어가도록 화면 폭에 맞춰 글자 크기를 줄입니다. */}
            <h1 className="text-[clamp(0.9rem,4.6vw,2.25rem)] font-extrabold leading-tight tracking-tight">{t("greeting")}</h1>
            <p className="max-w-lg text-sm leading-6 text-ink/70 sm:text-base">
              {t("heroSub")}
            </p>
          </div>
          <SearchBar onSearch={(q) => router.push(`/explore${buildQuery({ q })}`)} />
          <button
            type="button"
            onClick={() => router.push("/planner")}
            className="inline-flex items-center gap-2 rounded-pill bg-ink px-4 py-2.5 text-sm font-semibold text-white transition hover:bg-secondary"
          >
            <Sparkles size={16} aria-hidden="true" />
            {t("aiPlan")}
            <ArrowDown size={15} aria-hidden="true" />
          </button>
        </div>
      </section>

      <section aria-label={t("themeSection")} className="space-y-3">
        <div>
          <p className="text-xs font-bold tracking-widest text-secondary">FIND YOUR JEJU</p>
          <h2 className="mt-1 text-xl font-extrabold">{t("themeHeading")}</h2>
        </div>
        <ThemeChips themes={THEMES} onSelect={(theme) => router.push(`/explore${buildQuery({ theme })}`)} />
      </section>

      <section aria-label={t("weatherSection")}>
        {weather.loading ? (
          <Loading text={t("weatherLoading")} />
        ) : weather.error ? (
          <ErrorState message={weather.error} onRetry={weather.retry} />
        ) : weather.data ? (
          <WeatherBanner weather={weather.data} />
        ) : null}
      </section>

      <section aria-label={t("pickedSection")} className="space-y-3">
        <div className="flex items-end justify-between gap-4">
          <div>
            <p className="text-xs font-bold tracking-widest text-secondary">PICKED FOR YOU</p>
            <h2 className="mt-1 text-xl font-extrabold">{t("pickedSection")}</h2>
          </div>
          {recommended.length > 1 && (
            <div className="flex shrink-0 gap-2">
              <button
                type="button"
                aria-label={t("prevSpot")}
                aria-controls="recommended-spots"
                onClick={() => scrollRecommended(-1)}
                className="flex size-10 items-center justify-center rounded-full border border-line bg-surface text-ink shadow-sm transition hover:border-primary hover:text-primary"
              >
                <ChevronLeft size={20} aria-hidden="true" />
              </button>
              <button
                type="button"
                aria-label={t("nextSpot")}
                aria-controls="recommended-spots"
                onClick={() => scrollRecommended(1)}
                className="flex size-10 items-center justify-center rounded-full border border-line bg-surface text-ink shadow-sm transition hover:border-primary hover:text-primary"
              >
                <ChevronRight size={20} aria-hidden="true" />
              </button>
            </div>
          )}
        </div>
        {loading ? (
          <Loading />
        ) : error ? (
          <ErrorState message={error} onRetry={retry} />
        ) : (
          <div
            ref={recommendedRef}
            id="recommended-spots"
            className="no-scrollbar -mx-4 flex snap-x gap-4 overflow-x-auto scroll-smooth px-4 pb-2"
          >
            {recommended.map((spot, index) => (
              <SpotCard key={`${spot.id}-${index}`} spot={spot} className="w-64 shrink-0 snap-start" favorites={cardFavorites} />
            ))}
          </div>
        )}
      </section>

      <section aria-labelledby="seasonal-heading" className="space-y-3 rounded-card border border-primary-line bg-primary-soft p-5">
        <div className="flex flex-wrap items-end justify-between gap-3">
          <div>
            <p className="text-xs font-bold tracking-widest text-primary-dark">JEJU IN SEASON</p>
            <h2 id="seasonal-heading" className="mt-1 text-xl font-extrabold">{t("seasonTitle", { month })}</h2>
            <p className="mt-1 text-sm text-muted">{t("seasonSub")}</p>
          </div>
          <button
            type="button"
            onClick={() => router.push(`/local${buildQuery({ month })}`)}
            className="inline-flex items-center gap-1 text-sm font-semibold text-secondary hover:underline"
          >
            {t("moreLocal")} <ArrowRight size={16} aria-hidden="true" />
          </button>
        </div>
        {season.loading ? (
          <Loading text={t("seasonLoading")} />
        ) : season.error ? (
          <ErrorState message={season.error} onRetry={season.retry} />
        ) : season.data && season.data.flowers.length + season.data.products.length > 0 ? (
          <ul className="grid gap-3 sm:grid-cols-2">
            {season.data.flowers.slice(0, 2).map((flower) => (
              <li key={flower.id} className="rounded-card border border-line bg-surface p-4">
                <p className="text-xs font-semibold text-secondary">{t("flowerOfMonth")}</p>
                <h3 className="mt-1 font-bold">{flower.name}</h3>
                <p className="mt-1 line-clamp-2 text-sm text-muted">{flower.story}</p>
              </li>
            ))}
            {season.data.products.slice(0, 2).map((product) => (
              <li key={product.id} className="rounded-card border border-line bg-surface p-4">
                <p className="text-xs font-semibold text-primary-dark">{t("productOfSeason", { area: product.area })}</p>
                <h3 className="mt-1 font-bold">{product.name}</h3>
                <p className="mt-1 line-clamp-2 text-sm text-muted">{product.note}</p>
              </li>
            ))}
          </ul>
        ) : (
          <p className="rounded-card border border-line bg-surface p-4 text-sm text-muted">
            {t("seasonEmpty")}
          </p>
        )}
      </section>
      {pairs.length > 0 && (
        <section aria-labelledby="pairs-heading" className="space-y-3">
          <div className="flex flex-wrap items-end justify-between gap-3">
            <div>
              <h2 id="pairs-heading" className="text-xl font-extrabold">{t("pairTitle", { month })}</h2>
              <p className="mt-1 text-sm text-muted">{t("pairSub")}</p>
            </div>
            <Link href={`/local${buildQuery({ month })}`} className="inline-flex items-center gap-1 text-sm font-semibold text-secondary hover:underline">
              {t("pairMore")} <ArrowRight size={16} aria-hidden="true" />
            </Link>
          </div>
          <ul className="grid gap-3 sm:grid-cols-3">
            {pairs.map((pair) => (
              <li key={pair.drink.id}>
                <Link
                  href={`/local${buildQuery({ month })}#drink-${pair.drink.id}`}
                  className="block h-full rounded-card border border-line bg-surface p-4 transition hover:border-primary/35 hover:shadow-md"
                >
                  <p className="text-xs font-semibold text-primary-dark">{pair.drink.kind}</p>
                  <h3 className="mt-1 font-bold">{pair.drink.name}</h3>
                  <p className="mt-1 text-sm text-muted">{t("pairWith", { food: pair.food, product: pair.product.name })}</p>
                </Link>
              </li>
            ))}
          </ul>
        </section>
      )}
      <CardFavoritesNotice fav={cardFavorites} />
    </div>
  );
}
