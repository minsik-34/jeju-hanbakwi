"use client";

// 탐색: 검색어와 테마를 주소의 쿼리(?q=&theme=)와 항상 맞춥니다.
// → 새로고침하거나 주소를 공유해도 같은 화면이 나옵니다.
import { Suspense, useMemo } from "react";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { FilterSelect } from "@/components/FilterSelect";
import { SearchBar } from "@/components/SearchBar";
import { SpotCard } from "@/components/SpotCard";
import { SpotMap3DView } from "@/components/SpotMap3DView";
import { SpotMapView } from "@/components/SpotMapView";
import { Empty, ErrorState, Loading } from "@/components/States";
import { ThemeChips } from "@/components/ThemeChips";
import { useSpots } from "@/hooks/useSpots";
import { buildQuery } from "@/lib/format";
import { findSpots, THEMES } from "@/lib/spots";
import { chip } from "@/components/ui";

// useSearchParams 를 쓰는 화면은 Suspense 로 감싸야 빌드가 통과합니다.
export default function ExplorePage() {
  return (
    <Suspense fallback={<Loading />}>
      <Explore />
    </Suspense>
  );
}

function Explore() {
  const router = useRouter();
  const pathname = usePathname();
  const searchParams = useSearchParams();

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

  // 3) 서버에서 받은 전체 목록을 화면 안에서 거릅니다.
  const { data, error, loading, retry } = useSpots();
  const spots = useMemo(
    () => findSpots(data ?? [], { q, theme, area, indoor: indoorText === "" ? undefined : indoorText === "true" }),
    [data, q, theme, area, indoorText],
  );

  return (
    <div className="space-y-5">
      <h1 className="text-2xl font-extrabold">탐색</h1>

      {/* key={q}: 주소의 q 가 바뀌면 입력창도 새로 만들어 글자를 맞춥니다 */}
      <SearchBar key={q} initial={q} onSearch={(text) => update({ q: text })} />

      <ThemeChips themes={THEMES} selected={theme} onSelect={(t) => update({ theme: t })} />

      <div className="flex flex-wrap items-center gap-3">
        <FilterSelect
          label="지역"
          value={area}
          options={["제주시", "서귀포시", "동부", "서부"]}
          onChange={(value) => update({ area: value })}
        />
        <div className="flex gap-2" role="group" aria-label="실내 실외">
          {[
            { label: "전체", value: "" },
            { label: "실내", value: "true" },
            { label: "실외", value: "false" },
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
            필터 지우기
          </button>
        )}
        <div className="ml-auto flex gap-2" role="group" aria-label="보는 방식">
          {[
            { label: "목록", value: "" },
            { label: "지도", value: "map" },
            { label: "3D 지도", value: "3d" },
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
        <Empty title="조건에 맞는 장소가 없어요" hint="검색어나 테마를 바꿔 보세요." />
      ) : (
        <>
          <p className="text-sm text-muted">총 {spots.length}곳</p>
          {view === "3d" ? (
            <SpotMap3DView spots={spots} className="h-[60vh] w-full rounded-card border border-line" />
          ) : view === "map" ? (
            <SpotMapView spots={spots} className="h-[60vh] w-full rounded-card border border-line" />
          ) : (
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4">
              {spots.map((spot, index) => <SpotCard key={`${spot.id}-${index}`} spot={spot} />)}
            </div>
          )}
        </>
      )}
    </div>
  );
}
