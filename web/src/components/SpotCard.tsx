"use client";

// 관광지 카드 한 장. 홈·탐색에서 같이 씁니다.
import Link from "next/link";
import { Heart } from "lucide-react";
import type { CardFavorites } from "@/hooks/useCardFavorites";
import { favorites as favoritesDict } from "@/lib/i18n/favorites";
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
  /** 있으면 카드 오른쪽 위에 ♡ 를 둡니다(화면 하나가 useCardFavorites 를 한 번만 쓰고 넘겨 줍니다). */
  favorites?: CardFavorites;
};

export function SpotCard({ spot, className = "", favorites }: Props) {
  const lang = useLang();
  const tf = useT(favoritesDict);
  const on = favorites?.isOn(spot.id) ?? false;
  return (
    <article className={`group relative overflow-hidden rounded-card border border-line bg-surface shadow-sm transition duration-200 hover:-translate-y-1 hover:border-primary/35 hover:shadow-lg ${className}`}>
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
      {/* 카드 전체가 링크라서 ♡ 는 링크 바깥(형제)에 둡니다. 눌러도 상세로 넘어가지 않습니다. */}
      {favorites?.enabled && (
        <button
          type="button"
          aria-pressed={on}
          aria-label={on ? tf("remove", { name: spot.title }) : tf("add", { name: spot.title })}
          className="absolute right-2 top-2 rounded-pill bg-surface/90 p-2 text-primary shadow-sm hover:bg-primary-soft"
          onClick={() => favorites.toggle(spot.id)}
        >
          <Heart size={18} fill={on ? "currentColor" : "none"} aria-hidden="true" />
        </button>
      )}
    </article>
  );
}
