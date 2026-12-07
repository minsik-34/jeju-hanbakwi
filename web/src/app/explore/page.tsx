"use client";

// 탐색: 검색어와 테마를 주소의 쿼리(?q=&theme=)와 항상 맞춥니다.
// → 새로고침하거나 주소를 공유해도 같은 화면이 나옵니다.
import { Suspense } from "react";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { FilterSelect } from "@/components/FilterSelect";
import { SearchBar } from "@/components/SearchBar";
import { CardFavoritesNotice } from "@/components/LoginToast";
import { SpotCard } from "@/components/SpotCard";
import { SpotMap3DView } from "@/components/SpotMap3DView";
import { SpotMapView } from "@/components/SpotMapView";
import { Empty, ErrorState, Loading } from "@/components/States";
import { ThemeChips } from "@/components/ThemeChips";
import { useCardFavorites } from "@/hooks/useCardFavorites";
import { useSpotSearch } from "@/hooks/useSpots";
import { buildQuery } from "@/lib/format";
import { THEMES } from "@/lib/spots";
import { btnOutline, chip } from "@/components/ui";
import { explore } from "@/lib/i18n/explore";
import { useT } from "@/lib/i18n/useLang";

// useSearchParams 를 쓰는 화면은 Suspense 로 감싸야 빌드가 통과합니다.
export default function ExplorePage() {
  return (
    <Suspense fallback={<Loading />}>
      <Explore />
    </Suspense>
  );
}

function Explore() {
  const cardFavorites = useCardFavorites();
  const router = useRouter();
  const pathname = usePathname();
  const searchParams = useSearchParams();
  const t = useT(explore);

  // 1) 주소에서 현재 검색어와 테마를 읽습니다.
  const q = searchParams.get("q") ?? "";
  const theme = searchParams.get("theme") ?? "";
  const area = searchParams.get("area") ?? "";
  const indoorText = searchParams.get("indoor") ?? "";
  const view = searchParams.get("view") ?? "";

  // 2) 바꾸면 주소를 바꿉니다.
  function update(changes: Record<string, string>) {
    router.replace(`${pathname}${buildQuery({ q, theme, area, indoor: indoorText, view, ...changes })}`, { scroll: false });
  }

  // 3) 검색 · 거르기는 서버가 하고, 목록은 첫 쪽만 받은 뒤 "더 보기"로 이어 받습니다.
  //    지도는 조건에 맞는 곳을 모두 보여야 하므로 한 번에 모두 받습니다.
  const { items: spots, total, error, loading, retry, hasMore, loadMore, loadingMore, moreError } = useSpotSearch(
    { q, theme, area, indoor: indoorText === "" ? undefined : indoorText === "true" },
    view !== "",
  );

  return (
    <div className="space-y-5">
      <h1 className="text-2xl font-extrabold">{t("title")}</h1>

      {/* key={q}: 주소의 q 가 바뀌면 입력창도 새로 만들어 글자를 맞춥니다 */}
      <SearchBar key={q} initial={q} onSearch={(text) => update({ q: text })} />

      <ThemeChips themes={THEMES} selected={theme} onSelect={(value) => update({ theme: value })} />

      <div className="flex flex-wrap items-center gap-3">
        <FilterSelect
          label={t("area")}
          value={area}
          options={["제주시", "서귀포시", "동부", "서부"]}
          onChange={(value) => update({ area: value })}
        />
        <div className="flex gap-2" role="group" aria-label={t("indoorOutdoor")}>
          {[
            { label: t("all"), value: "" },
            { label: t("indoor"), value: "true" },
            { label: t("outdoor"), value: "false" },
          ].map((option) => (
            <button
              key={option.label}
              type="button"
              aria-pressed={indoorText === option.value}
              onClick={() => update({ indoor: option.value })}
              className={chip(indoorText === option.value)}
            >
              {option.label}
            </button>
          ))}
        </div>
        {(q || theme || area || indoorText) && (
          <button
            type="button"
            className="text-sm text-muted underline"
            onClick={() => router.replace(pathname, { scroll: false })}
          >
            {t("clearFilters")}
          </button>
        )}
        <div className="ml-auto flex gap-2" role="group" aria-label={t("viewMode")}>
          {[
            { label: t("viewList"), value: "" },
            { label: t("viewMap"), value: "map" },
            { label: t("view3d"), value: "3d" },
          ].map((option) => (
            <button
              key={option.label}
              type="button"
              aria-pressed={view === option.value}
              onClick={() => update({ view: option.value })}
              className={chip(view === option.value)}
            >
              {option.label}
            </button>
          ))}
        </div>
      </div>

      {loading ? (
        <Loading />
      ) : error ? (
        <ErrorState message={error} onRetry={retry} />
      ) : spots.length === 0 ? (
        <Empty title={t("emptyTitle")} hint={t("emptyHint")} />
      ) : (
        <>
          <p className="text-sm text-muted">{t("total", { n: total })}</p>
          {view === "3d" ? (
            <SpotMap3DView spots={spots} className="h-[60vh] w-full rounded-card border border-line" />
          ) : view === "map" ? (
            <SpotMapView spots={spots} className="h-[60vh] w-full rounded-card border border-line" />
          ) : (
            <>
              <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4">
                {spots.map((spot) => <SpotCard key={spot.id} spot={spot} favorites={cardFavorites} />)}
              </div>
              <CardFavoritesNotice fav={cardFavorites} />
              {moreError && (
                <p role="alert" className="text-center text-sm text-muted">{moreError}</p>
              )}
              {hasMore && (
                <div className="flex justify-center">
                  <button type="button" className={btnOutline} onClick={loadMore} disabled={loadingMore}>
                    {loadingMore ? t("loadingMore") : t("loadMore")}
                  </button>
                </div>
              )}
            </>
          )}
        </>
      )}
    </div>
  );
}
