"use client";

// 내 주제: 제주 술 · 특산품 (탐라아라길 양조장 과제)
// 맨 위 안내 → 알기(이달의 꽃 · 제철 특산품) → 찾기(전통주) → 경험하기(양조장)
// 고른 달과 술은 주소(?month=&drink=)에 둡니다. → 새로고침 · 공유해도 같은 화면
import { Suspense, useState } from "react";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { Gift, Heart, Info, MapPin } from "lucide-react";
import { BreweryMapView } from "@/components/BreweryMapView";
import { SeasonCalendar } from "@/components/SeasonCalendar";
import { SpotImage } from "@/components/SpotImage";
import { Empty, ErrorState, Loading } from "@/components/States";
import { card, chip } from "@/components/ui";
import { useAuth } from "@/hooks/useAuth";
import { useBreweries, useDrinks, useGift, useProducts, useSeason } from "@/hooks/useLocal";
import { useLocalFavorites } from "@/hooks/useLocalFavorites";
import { buildQuery } from "@/lib/format";
import { local, monthLabel, type LocalKey } from "@/lib/i18n/local";
import { labelFor } from "@/lib/i18n/explore";
import { useLang, useT } from "@/lib/i18n/useLang";
import { breweriesFor, breweryPins, currentMonth, monthsParts, MONTHS } from "@/lib/local";
import { httpUrlOrNull } from "@/lib/safeUrl";
import { bestPairs, drinksForProduct, foodLinks, monthToShow } from "@/lib/pairing";
import type { Brewery, GiftBudget, GiftRecipient, LocalItemType } from "@/lib/types";

// 서버가 준 종류(과일 · 탁주 등)를 고른 언어의 이름으로. 표에 없으면 그대로 보여 줍니다.
function ValueLabel({ value }: { value: string }) {
  const lang = useLang();
  return <>{labelFor(lang, value)}</>;
}

const BUDGETS: { value: GiftBudget; label: LocalKey }[] = [
  { value: "small", label: "budgetSmall" },
  { value: "mid", label: "budgetMid" },
  { value: "big", label: "budgetBig" },
];
// 서버에 보내는 값은 한국어 그대로, 화면에 보이는 이름만 번역합니다.
const RECIPIENTS: { value: GiftRecipient; label: LocalKey }[] = [
  { value: "부모님", label: "recipientParents" },
  { value: "친구", label: "recipientFriend" },
  { value: "동료", label: "recipientColleague" },
  { value: "아이", label: "recipientChild" },
];

// useSearchParams 를 쓰는 화면은 Suspense 로 감싸야 빌드가 통과합니다.
export default function LocalPage() {
  return (
    <Suspense fallback={<Loading />}>
      <Local />
    </Suspense>
  );
}

function Local() {
  const t = useT(local);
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

  // 달 목록 글: 12 · 1 · 2월 / Dec · Jan · Feb / 12 · 1 · 2月, 열두 달 모두면 "연중"
  function months(list: number[]): string {
    const parts = monthsParts(list);
    if (parts.kind === "none") return "";
    if (parts.kind === "all") return t("allYear");
    return t("monthsList", { list: parts.months.map((m) => t(`m${m}` as LocalKey)).join(" · ") });
  }

  const season = useSeason(month);
  const drinks = useDrinks();
  const breweries = useBreweries();
  const allProducts = useProducts();

  // 페어링: 칩을 누르면 해당 칸으로 이동합니다(고른 달은 그 특산품이 제철인 달로 맞춤).
  const productList = allProducts.data?.items ?? [];
  const drinkList = drinks.data?.items ?? [];
  function goTo(id: string) {
    // 달이 바뀌어 목록이 다시 그려진 뒤에 찾도록 한 박자 늦춥니다.
    setTimeout(() => document.getElementById(id)?.scrollIntoView({ behavior: "smooth", block: "center" }), 150);
  }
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
        aria-label={on ? t("favRemove", { name }) : t("favAdd", { name })}
        className="shrink-0 rounded-pill p-1 text-primary hover:bg-primary-soft"
        onClick={() => (auth.session ? void favorites.toggle(type, id) : setAskLogin(true))}
      >
        <Heart size={18} fill={on ? "currentColor" : "none"} aria-hidden="true" />
      </button>
    );
  }

  return (
    <div className="space-y-8">
      <h1 className="text-2xl font-extrabold">{t("pageTitle")}</h1>

      {/* 기업의 조건: 학습용 표시와 음주 안내를 늘 맨 위에. 글은 서버가 보내 준 그대로 씁니다. */}
      {notice && (
        <p role="note" className="flex gap-2 rounded-card border border-primary bg-surface p-4 text-sm leading-relaxed">
          <Info size={18} className="mt-0.5 shrink-0 text-primary" aria-hidden="true" />
          {notice}
        </p>
      )}

      {/* 하트를 누른 자리에서 멀리 있는 안내는 눈에 띄지 않으므로, 화면 아래에 떠 있는 안내로 보여 줍니다. */}
      {askLogin && !auth.session && (
        <div
          role="status"
          className="fixed inset-x-4 bottom-4 z-50 mx-auto flex max-w-md items-center justify-between gap-3 rounded-card border border-primary bg-surface p-4 text-sm shadow-lg"
        >
          <span>{t("loginNeeded")}</span>
          <span className="flex shrink-0 items-center gap-3">
            <button type="button" className="font-semibold text-primary underline" onClick={() => void auth.signInWithGoogle("/local")}>
              {t("goLogin")}
            </button>
            <button type="button" aria-label="닫기" className="text-muted" onClick={() => setAskLogin(false)}>
              ✕
            </button>
          </span>
        </div>
      )}
      {favorites.error && <p role="alert" className="text-sm text-primary">{favorites.error}</p>}
      {auth.session && favorites.count > 0 && <p className="text-sm text-muted">{t("favCount", { n: favorites.count })}</p>}

      <SeasonCalendar month={month} onPick={(m) => update({ month: m })} />

      {productList.length > 0 && drinkList.length > 0 && (
        <section aria-labelledby="pair" className="space-y-3">
          <h2 id="pair" className="text-lg font-bold">
            {t("pairBestTitle", { month: monthLabel(t, month) })}
          </h2>
          {(() => {
            const pairs = bestPairs(productList, drinkList, month);
            return pairs.length === 0 ? (
              <p className="text-sm text-muted">{t("pairBestNone", { month: monthLabel(t, month) })}</p>
            ) : (
              <>
                <p className="text-sm text-muted">{t("pairBestHint")}</p>
                <ul className="flex flex-wrap gap-2">
                  {pairs.map((pair) => (
                    <li key={`${pair.product.id}:${pair.drink.id}`}>
                      <button type="button" className={chip(false)} onClick={() => goTo(`drink-${pair.drink.id}`)}>
                        {pair.product.name} + {pair.drink.name}
                      </button>
                    </li>
                  ))}
                </ul>
              </>
            );
          })()}
        </section>
      )}

      <section aria-labelledby="know" className="space-y-3">
        <h2 id="know" className="text-lg font-bold">
          {t("knowTitle", { month: monthLabel(t, month) })}
        </h2>
        <div className="no-scrollbar -mx-4 flex gap-2 overflow-x-auto px-4" role="group" aria-label={t("pickMonth")}>
          {MONTHS.map((m) => (
            <button key={m} type="button" className={chip(m === month)} aria-pressed={m === month} onClick={() => update({ month: m })}>
              {monthLabel(t, m)}
            </button>
          ))}
        </div>
        {season.loading ? (
          <Loading />
        ) : season.error ? (
          <ErrorState message={season.error} onRetry={season.retry} />
        ) : season.data && season.data.flowers.length + season.data.products.length === 0 ? (
          <Empty title={t("seasonEmpty", { month: monthLabel(t, month) })} hint={t("pickOtherMonth")} />
        ) : (
          season.data && (
            <div className="space-y-4">
              {season.data.flowers.map((f) => (
                <article key={f.id} className={`${card} space-y-1 p-4`}>
                  <h3 className="font-bold">🌼 {f.name}</h3>
                  <p className="text-sm text-muted">{t("bloomMonths", { months: months(f.months) })}</p>
                  <p className="text-sm leading-relaxed">{f.story}</p>
                </article>
              ))}
              <ul className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
                {season.data.products.map((p) => (
                  <li key={p.id} className={`${card} overflow-hidden`}>
                    <SpotImage imageUrl={p.image_url ?? null} title={p.name} tags={[]} className="aspect-16/9 w-full" />
                    <div className="space-y-1 p-4">
                      <div className="flex items-center gap-2 text-xs text-muted">
                        <span><ValueLabel value={p.kind} /></span>
                        <span aria-hidden="true">·</span>
                        <span>{p.area}</span>
                        <span className="ml-auto">{months(p.months)}</span>
                      </div>
                      <div className="flex items-start justify-between gap-2">
                        <h3 className="font-bold">{p.name}</h3>
                        {heart("product", p.id, p.name)}
                      </div>
                      <p className="text-sm text-muted">{p.note}</p>
                      {(() => {
                        const matched = drinksForProduct(p, drinkList);
                        return matched.length === 0 ? null : (
                          <p className="flex flex-wrap items-center gap-1.5 text-xs text-muted">
                            <span>{t("pairDrinksFor")}</span>
                            {matched.map((d) => (
                              <button
                                key={d.id}
                                type="button"
                                className="rounded-pill border border-secondary bg-secondary-soft px-2.5 py-0.5 font-medium text-secondary hover:underline"
                                onClick={() => goTo(`drink-${d.id}`)}
                              >
                                {d.name}
                              </button>
                            ))}
                          </p>
                        );
                      })()}
                      {/* 사진이 있을 때만 출처를 밝힙니다. 글자를 누르면 원본 설명 쪽으로 */}
                      {p.image_url && p.image_credit && (
                        <p className="text-xs text-muted">
                          {t("photo")}{" "}
                          {httpUrlOrNull(p.image_source_url) ? (
                            <a href={httpUrlOrNull(p.image_source_url) ?? undefined} target="_blank" rel="noreferrer" className="underline">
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
                <p className="text-xs text-muted">{t("photoNote")}</p>
              )}
            </div>
          )
        )}
      </section>

      <section aria-labelledby="find" className="space-y-3">
        <h2 id="find" className="text-lg font-bold">
          {t("findTitle")}
        </h2>
        {drinks.loading ? (
          <Loading />
        ) : drinks.error ? (
          <ErrorState message={drinks.error} onRetry={drinks.retry} />
        ) : !drinks.data?.items.length ? (
          <Empty title={t("noDrinks")} />
        ) : (
          <ul className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
            {drinks.data.items.map((d) => (
              <li key={d.id} id={`drink-${d.id}`} className={`${card} flex scroll-mt-24 flex-col gap-2 p-4`}>
                <div className="flex items-start justify-between gap-2">
                  <div>
                    <h3 className="font-bold">{d.name}</h3>
                    <span className="text-xs text-muted"><ValueLabel value={d.kind} /></span>
                  </div>
                  {heart("drink", d.id, d.name)}
                </div>
                <p className="text-sm leading-relaxed">{d.story}</p>
                <p className="text-sm text-muted">{t("taste", { taste: d.taste })}</p>
                <div className="text-sm text-muted">
                  <p>{t("pairing", { list: "" }).replace(/\s*$/, "")}</p>
                  <ul className="mt-1 flex flex-wrap gap-1.5">
                    {foodLinks(d, productList, month).map((link) => {
                      const hit = link.products[0];
                      return (
                        <li key={link.food}>
                          {hit ? (
                            <button
                              type="button"
                              title={t("pairChipTip", { food: link.food, name: hit.product.name })}
                              className="rounded-pill border border-secondary bg-secondary-soft px-2.5 py-0.5 text-xs font-medium text-secondary hover:underline"
                              onClick={() => {
                                update({ month: monthToShow(hit.product, month) });
                                goTo("know");
                              }}
                            >
                              {link.food}
                              {hit.inSeason && <span className="ml-1 font-bold">· {t("pairInSeason")}</span>}
                            </button>
                          ) : (
                            <span className="rounded-pill border border-line px-2.5 py-0.5 text-xs">{link.food}</span>
                          )}
                        </li>
                      );
                    })}
                  </ul>
                </div>
                <button
                  type="button"
                  className="mt-auto self-start text-sm font-semibold text-secondary hover:underline"
                  onClick={() => {
                    update({ drink: d.name });
                    // 지도가 그 양조장으로 옮겨 가는 것이 보이도록 양조장 칸으로 내려갑니다.
                    document.getElementById("visit")?.scrollIntoView({ behavior: "smooth" });
                  }}
                >
                  {t("seeBrewery")}
                </button>
              </li>
            ))}
          </ul>
        )}
      </section>

      <section aria-labelledby="visit" className="space-y-3">
        <h2 id="visit" className="text-lg font-bold">
          {t("visitTitle")}{drink && ` (${drink})`}
        </h2>
        {drink && (
          <button type="button" className={chip(false)} onClick={() => update({ drink: "" })}>
            {t("allBreweries")}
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
  const t = useT(local);
  if (items.length === 0) return <Empty title={drink ? t("breweryNotFound", { drink }) : t("noBreweries")} />;
  return (
    <ul className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
      {items.map((b) => (
        <li key={b.id} className={`${card} space-y-1 p-4`}>
          <h3 className="font-bold">{b.name}</h3>
          <p className="flex items-center gap-1 text-sm text-muted">
            <MapPin size={14} aria-hidden="true" />
            {b.area} {b.town} {t("approxParen")}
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
  const t = useT(local);
  const [budget, setBudget] = useState<GiftBudget>("mid");
  const [recipient, setRecipient] = useState<GiftRecipient>("친구");
  const [drink, setDrink] = useState(false);
  const gift = useGift({ budget, recipient, drink, month });

  return (
    <section aria-labelledby="gift" className="space-y-3">
      <h2 id="gift" className="flex items-center gap-2 text-lg font-bold">
        <Gift size={20} className="text-primary" aria-hidden="true" />
        {t("giftTitle", { month: monthLabel(t, month) })}
      </h2>
      <div className={`${card} space-y-3 p-4`}>
        <div className="flex flex-wrap gap-2" role="group" aria-label={t("budget")}>
          {BUDGETS.map((b) => (
            <button key={b.value} type="button" className={chip(budget === b.value)} aria-pressed={budget === b.value} onClick={() => setBudget(b.value)}>
              {t(b.label)}
            </button>
          ))}
        </div>
        <div className="flex flex-wrap gap-2" role="group" aria-label={t("recipient")}>
          {RECIPIENTS.map((r) => (
            <button key={r.value} type="button" className={chip(recipient === r.value)} aria-pressed={recipient === r.value} onClick={() => setRecipient(r.value)}>
              {t(r.label)}
            </button>
          ))}
        </div>
        <label className="flex items-center gap-2 text-sm">
          <input type="checkbox" checked={drink} onChange={(e) => setDrink(e.target.checked)} />
          {t("withLiquor")}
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
              <Empty title={t("noGifts")} hint={t("pickOtherMonth")} />
            ) : (
              <ul className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
                {gift.data.items.map((item) => (
                  <li key={`${item.type}-${item.id}`} className={`${card} space-y-1 p-4`}>
                    <div className="flex items-center gap-2 text-xs text-muted">
                      <span>{item.type === "drink" ? t("typeDrink") : t("typeProduct")}</span>
                      <span aria-hidden="true">·</span>
                      <span><ValueLabel value={item.kind} /></span>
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
