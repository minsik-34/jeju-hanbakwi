"use client";

// 관광지 카드 한 장. 홈·탐색에서 같이 씁니다.
import Link from "next/link";
import { spot as spotDict } from "@/lib/i18n/spot";
import { labelFor } from "@/lib/i18n/explore";
import { useLang, useT } from "@/lib/i18n/useLang";
import type { Spot } from "@/lib/types";
import { SpotImage } from "./SpotImage";

export function IndoorBadge({ indoor }: { indoor: boolean }) {
  const t = useT(spotDict);
  return (
    <span className="rounded-pill bg-secondary-soft px-2.5 py-0.5 text-xs font-semibold text-secondary">
      {indoor ? t("indoor") : t("outdoor")}
    </span>
  );
}

type Props = {
  spot: Spot;
  className?: string;
};

export function SpotCard({ spot, className = "" }: Props) {
  const lang = useLang();
  return (
    <article className={`group overflow-hidden rounded-card border border-line bg-surface shadow-sm transition duration-200 hover:-translate-y-1 hover:border-primary/35 hover:shadow-lg ${className}`}>
      <Link href={`/spots/${spot.id}`} className="block">
        <div className="overflow-hidden">
          <SpotImage imageUrl={spot.image_url} title={spot.title} tags={spot.theme_tags} className="aspect-4/3 w-full transition duration-300 group-hover:scale-[1.03]" />
        </div>
        <div className="space-y-1.5 p-4">
          <div className="flex items-center gap-2 text-xs text-muted">
            <span>{labelFor(lang, spot.category)}</span>
            <span aria-hidden="true">·</span>
            <span>{labelFor(lang, spot.area)}</span>
            <span className="ml-auto">
              <IndoorBadge indoor={spot.indoor} />
            </span>
          </div>
          <h3 className="font-bold transition-colors group-hover:text-primary">{spot.title}</h3>
          <p className="line-clamp-2 text-sm text-muted">{spot.one_liner}</p>
        </div>
      </Link>
    </article>
  );
}
