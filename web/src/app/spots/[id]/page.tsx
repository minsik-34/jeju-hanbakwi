"use client";

// 상세: 큰 사진 → 분류·지역 → 제목 → 한 줄 소개 → 태그 → 실내/실외 → 소개 글 → 주소
import Link from "next/link";
import { useParams } from "next/navigation";
import { MapPin } from "lucide-react";
import { FavoriteSpotButton } from "@/components/FavoriteSpotButton";
import { Reviews } from "@/components/Reviews";
import { SpotImage } from "@/components/SpotImage";
import { IndoorBadge } from "@/components/SpotCard";
import { Empty, ErrorState, Loading } from "@/components/States";
import { useSpot } from "@/hooks/useSpots";
import { buildQuery } from "@/lib/format";
import { labelFor } from "@/lib/i18n/explore";
import { spotDetail } from "@/lib/i18n/spotDetail";
import { useLang, useT } from "@/lib/i18n/useLang";

export default function SpotDetailPage() {
  const params = useParams<{ id: string }>();
  const { data: spot, error, loading, retry } = useSpot(params.id);
  const t = useT(spotDetail);
  const lang = useLang();

  if (loading) return <Loading />;
  // 서버가 꺼졌을 때 등은 다시 시도. 없는 번호는 fetchSpot 이 null 로 돌려줍니다.
  if (error) return <ErrorState message={error} onRetry={retry} />;
  if (!spot) {
    return <Empty title={t("notFoundTitle")} hint={t("notFoundHint")} />;
  }

  return (
    <article className="mx-auto max-w-3xl space-y-5">
      <SpotImage imageUrl={spot.image_url} title={spot.title} tags={spot.theme_tags} className="aspect-16/9 w-full rounded-card" />

      <div className="flex items-center gap-2 text-sm text-muted">
        <span>{labelFor(lang, spot.category)}</span>
        <span aria-hidden="true">·</span>
        <span>{labelFor(lang, spot.area)}</span>
        <IndoorBadge indoor={spot.indoor} />
      </div>

      <div className="space-y-2">
        <div className="flex items-start justify-between gap-3">
          <h1 className="text-3xl font-extrabold">{spot.title}</h1>
          <FavoriteSpotButton spotId={spot.id} title={spot.title} />
        </div>
        <p className="text-lg text-muted">{spot.one_liner}</p>
      </div>

      {spot.theme_tags.length > 0 && (
        <ul className="flex flex-wrap gap-2" aria-label={t("themeTags")}>
          {spot.theme_tags.map((tag) => (
            <li key={tag}>
              <Link
                href={`/explore${buildQuery({ theme: tag })}`}
                className="rounded-pill bg-secondary-soft px-3 py-1 text-sm font-medium text-secondary hover:underline"
              >
                #{labelFor(lang, tag)}
              </Link>
            </li>
          ))}
        </ul>
      )}

      <p className="whitespace-pre-line leading-relaxed">{spot.overview}</p>

      <p className="flex items-start gap-2 text-sm text-muted">
        <MapPin size={18} className="mt-0.5 shrink-0" aria-hidden="true" />
        {spot.address}
      </p>

      <Reviews spotId={params.id} />
    </article>
  );
}
