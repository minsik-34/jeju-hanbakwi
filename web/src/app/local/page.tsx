"use client";

// 내 주제: 제주 술 · 특산품 (탐라아라길 양조장 과제)
// 맨 위 안내 → 알기(이달의 꽃 · 제철 특산품) → 찾기(전통주) → 경험하기(양조장)
// 고른 달과 술은 주소(?month=&drink=)에 둡니다. → 새로고침 · 공유해도 같은 화면
import { Suspense, useState } from "react";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import Link from "next/link";
import { Gift, Heart, Info, MapPin } from "lucide-react";
import { BreweryMapView } from "@/components/BreweryMapView";
import { SpotImage } from "@/components/SpotImage";
import { Empty, ErrorState, Loading } from "@/components/States";
import { card, chip } from "@/components/ui";
import { useAuth } from "@/hooks/useAuth";
import { useBreweries, useDrinks, useGift, useSeason } from "@/hooks/useLocal";
import { useLocalFavorites } from "@/hooks/useLocalFavorites";
import { buildQuery } from "@/lib/format";
import { breweriesFor, breweryPins, currentMonth, formatMonths, MONTHS } from "@/lib/local";
import type { Brewery, GiftBudget, GiftRecipient, LocalItemType } from "@/lib/types";

const BUDGETS: { value: GiftBudget; label: string }[] = [
  { value: "small", label: "3만 원 안쪽" },
  { value: "mid", label: "3~7만 원" },
  { value: "big", label: "7만 원 넘게" },
];
const RECIPIENTS: GiftRecipient[] = ["부모님", "친구", "동료", "아이"];

// useSearchParams 를 쓰는 화면은 Suspense 로 감싸야 빌드가 통과합니다.
export default function LocalPage() {
  return (
    <Suspense fallback={<Loading />}>
      <Local />
    </Suspense>
  );
}

function Local() {
  const router = useRouter();
  const pathname = usePathname();
  const searchParams = useSearchParams();

  // 주소에 달이 없거나 틀리면 이번 달(한국 시간)
  const asked = Number(searchParams.get("month"));
  const month = MONTHS.includes(asked) ? asked : currentMonth();
  const drink = searchParams.get("drink") ?? "";

  function update(changes: Record<string, string | number>) {
    router.replace(`${pathname}${buildQuery({ month, drink, ...changes })}`, { scroll: false });
  }

  const season = useSeason(month);
  const drinks = useDrinks();
  const breweries = useBreweries();
  const notice = season.data?.notice ?? drinks.data?.notice;
  const auth = useAuth();
  const favorites = useLocalFavorites(auth.session?.access_token ?? null);
  // 로그인하지 않고 ♡ 를 누르면 안내를 보여 줍니다(로그인은 주제 상담 화면에 있음).
  const [askLogin, setAskLogin] = useState(false);
  function heart(type: LocalItemType, id: string, name: string) {
    const on = favorites.keys.has(`${type}:${id}`);
    return (
      <button
        type="button"
        aria-pressed={on}
        aria-label={on ? `${name} 찜 빼기` : `${name} 찜하기`}
        className="shrink-0 rounded-pill p-1 text-primary hover:bg-primary-soft"
        onClick={() => (auth.session ? void favorites.toggle(type, id) : setAskLogin(true))}
      >
        <Heart size={18} fill={on ? "currentColor" : "none"} aria-hidden="true" />
      </button>
    );
  }

  return (
    <div className="space-y-8">
      <h1 className="text-2xl font-extrabold">제주 술 · 특산품</h1>

      {/* 기업의 조건: 학습용 표시와 음주 안내를 늘 맨 위에. 글은 서버가 보내 준 그대로 씁니다. */}
      {notice && (
        <p role="note" className="flex gap-2 rounded-card border border-primary bg-surface p-4 text-sm leading-relaxed">
          <Info size={18} className="mt-0.5 shrink-0 text-primary" aria-hidden="true" />
          {notice}
        </p>
      )}

      {askLogin && !auth.session && (
        <p role="status" className="rounded-card border border-primary-line bg-primary-soft p-3 text-sm">
          찜은 로그인한 뒤에 할 수 있어요.{" "}
          <Link href="/chat" className="font-semibold text-primary underline">
            로그인하러 가기
          </Link>
        </p>
      )}
      {favorites.error && <p role="alert" className="text-sm text-primary">{favorites.error}</p>}
      {auth.session && favorites.count > 0 && <p className="text-sm text-muted">♥ 찜한 술 · 특산품 {favorites.count}개</p>}

      <section aria-labelledby="know" className="space-y-3">
        <h2 id="know" className="text-lg font-bold">
          알기 — {month}월의 꽃과 제철
        </h2>
        <div className="no-scrollbar -mx-4 flex gap-2 overflow-x-auto px-4" role="group" aria-label="달 고르기">
          {MONTHS.map((m) => (
            <button key={m} type="button" className={chip(m === month)} aria-pressed={m === month} onClick={() => update({ month: m })}>
              {m}월
            </button>
          ))}
        </div>
        {season.loading ? (
          <Loading />
        ) : season.error ? (
          <ErrorState message={season.error} onRetry={season.retry} />
        ) : season.data && season.data.flowers.length + season.data.products.length === 0 ? (
          <Empty title={`${month}월에 맞는 꽃과 특산품이 없어요`} hint="다른 달을 골라 보세요." />
        ) : (
          season.data && (
            <div className="space-y-4">
              {season.data.flowers.map((f) => (
                <article key={f.id} className={`${card} space-y-1 p-4`}>
                  <h3 className="font-bold">🌼 {f.name}</h3>
                  <p className="text-sm text-muted">피는 달 {formatMonths(f.months)}</p>
                  <p className="text-sm leading-relaxed">{f.story}</p>
                </article>
              ))}
              <ul className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
                {season.data.products.map((p) => (
                  <li key={p.id} className={`${card} overflow-hidden`}>
                    <SpotImage imageUrl={p.image_url ?? null} title={p.name} tags={[]} className="aspect-16/9 w-full" />
                    <div className="space-y-1 p-4">
                      <div className="flex items-center gap-2 text-xs text-muted">
                        <span>{p.kind}</span>
                        <span aria-hidden="true">·</span>
                        <span>{p.area}</span>
                        <span className="ml-auto">{formatMonths(p.months)}</span>
                      </div>
                      <div className="flex items-start justify-between gap-2">
                        <h3 className="font-bold">{p.name}</h3>
                        {heart("product", p.id, p.name)}
                      </div>
                      <p className="text-sm text-muted">{p.note}</p>
                      {/* 사진이 있을 때만 출처를 밝힙니다. 글자를 누르면 원본 설명 쪽으로 */}
                      {p.image_url && p.image_credit && (
                        <p className="text-xs text-muted">
                          사진:{" "}
                          {p.image_source_url ? (
                            <a href={p.image_source_url} target="_blank" rel="noreferrer" className="underline">
                              {p.image_credit}
                            </a>
                          ) : (
                            p.image_credit
                          )}
                        </p>
                      )}
                    </div>
                  </li>
                ))}
              </ul>
              {season.data.products.some((p) => p.image_url) && (
                <p className="text-xs text-muted">사진은 그 지역에서 찍은 것이 아니라 같은 종류의 예시 사진입니다.</p>
              )}
            </div>
          )
        )}
      </section>

      <section aria-labelledby="find" className="space-y-3">
        <h2 id="find" className="text-lg font-bold">
          찾기 — 제주 전통주
        </h2>
        {drinks.loading ? (
          <Loading />
        ) : drinks.error ? (
          <ErrorState message={drinks.error} onRetry={drinks.retry} />
        ) : !drinks.data?.items.length ? (
          <Empty title="아직 소개할 술이 없어요" />
        ) : (
          <ul className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
            {drinks.data.items.map((d) => (
              <li key={d.id} className={`${card} flex flex-col gap-2 p-4`}>
                <div className="flex items-start justify-between gap-2">
                  <div>
                    <h3 className="font-bold">{d.name}</h3>
                    <span className="text-xs text-muted">{d.kind}</span>
                  </div>
                  {heart("drink", d.id, d.name)}
                </div>
                <p className="text-sm leading-relaxed">{d.story}</p>
                <p className="text-sm text-muted">맛: {d.taste}</p>
                <p className="text-sm text-muted">어울리는 음식: {d.pairing.join(", ")}</p>
                <button
                  type="button"
                  className="mt-auto self-start text-sm font-semibold text-secondary hover:underline"
                  onClick={() => {
                    update({ drink: d.name });
                    // 지도가 그 양조장으로 옮겨 가는 것이 보이도록 양조장 칸으로 내려갑니다.
                    document.getElementById("visit")?.scrollIntoView({ behavior: "smooth" });
                  }}
                >
                  이 술을 빚는 곳 보기 →
                </button>
              </li>
            ))}
          </ul>
        )}
      </section>

      <section aria-labelledby="visit" className="space-y-3">
        <h2 id="visit" className="text-lg font-bold">
          경험하기 — 양조장{drink && ` (${drink})`}
        </h2>
        {drink && (
          <button type="button" className={chip(false)} onClick={() => update({ drink: "" })}>
            모든 양조장 보기
          </button>
        )}
        {breweries.loading ? (
          <Loading />
        ) : breweries.error ? (
          <ErrorState message={breweries.error} onRetry={breweries.retry} />
        ) : (
          <>
            <BreweryMapView pins={breweryPins(breweries.data?.items ?? [], drink)} className="h-80 w-full rounded-card border border-line" />
            <BreweryList items={breweriesFor(breweries.data?.items ?? [], drink)} drink={drink} />
          </>
        )}
      </section>

      <GiftHelper month={month} />
    </div>
  );
}

function BreweryList({ items, drink }: { items: Brewery[]; drink: string }) {
  if (items.length === 0) return <Empty title={drink ? `${drink}을(를) 빚는 곳을 찾지 못했어요` : "양조장 정보가 없어요"} />;
  return (
    <ul className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
      {items.map((b) => (
        <li key={b.id} className={`${card} space-y-1 p-4`}>
          <h3 className="font-bold">{b.name}</h3>
          <p className="flex items-center gap-1 text-sm text-muted">
            <MapPin size={14} aria-hidden="true" />
            {b.area} {b.town} (대략의 위치)
          </p>
          <p className="text-sm">{b.drinks.join(" · ")}</p>
          {b.note && <p className="text-sm text-muted">{b.note}</p>}
        </li>
      ))}
    </ul>
  );
}

// 선물 고르기 — 예산 · 받는 사람 · 술 포함 여부를 고르면 서버가 DB 의 제철 특산품 · 술로 조합을 골라 줍니다.
function GiftHelper({ month }: { month: number }) {
  const [budget, setBudget] = useState<GiftBudget>("mid");
  const [recipient, setRecipient] = useState<GiftRecipient>("친구");
  const [drink, setDrink] = useState(false);
  const gift = useGift({ budget, recipient, drink, month });

  return (
    <section aria-labelledby="gift" className="space-y-3">
      <h2 id="gift" className="flex items-center gap-2 text-lg font-bold">
        <Gift size={20} className="text-primary" aria-hidden="true" />
        선물 고르기 — {month}월
      </h2>
      <div className={`${card} space-y-3 p-4`}>
        <div className="flex flex-wrap gap-2" role="group" aria-label="예산">
          {BUDGETS.map((b) => (
            <button key={b.value} type="button" className={chip(budget === b.value)} aria-pressed={budget === b.value} onClick={() => setBudget(b.value)}>
              {b.label}
            </button>
          ))}
        </div>
        <div className="flex flex-wrap gap-2" role="group" aria-label="받는 사람">
          {RECIPIENTS.map((r) => (
            <button key={r} type="button" className={chip(recipient === r)} aria-pressed={recipient === r} onClick={() => setRecipient(r)}>
              {r}
            </button>
          ))}
        </div>
        <label className="flex items-center gap-2 text-sm">
          <input type="checkbox" checked={drink} onChange={(e) => setDrink(e.target.checked)} />
          전통주도 함께 (만 19세 이상에게만)
        </label>
      </div>
      {gift.loading ? (
        <Loading />
      ) : gift.error ? (
        <ErrorState message={gift.error} onRetry={gift.retry} />
      ) : (
        gift.data && (
          <div className="space-y-2">
            {gift.data.items.length === 0 ? (
              <Empty title="고를 수 있는 선물이 없어요" hint="다른 달을 골라 보세요." />
            ) : (
              <ul className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
                {gift.data.items.map((item) => (
                  <li key={`${item.type}-${item.id}`} className={`${card} space-y-1 p-4`}>
                    <div className="flex items-center gap-2 text-xs text-muted">
                      <span>{item.type === "drink" ? "🍶 전통주" : "🎁 특산품"}</span>
                      <span aria-hidden="true">·</span>
                      <span>{item.kind}</span>
                    </div>
                    <h3 className="font-bold">{item.name}</h3>
                    <p className="text-sm text-muted">{item.reason}</p>
                  </li>
                ))}
              </ul>
            )}
            <p className="text-xs text-muted">{gift.data.note}</p>
          </div>
        )
      )}
    </section>
  );
}
