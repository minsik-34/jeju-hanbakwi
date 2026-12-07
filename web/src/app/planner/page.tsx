"use client";

import { Suspense, useState, type FormEvent } from "react";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { Bookmark, CalendarDays, Sparkles } from "lucide-react";
import { ItineraryView } from "@/components/ItineraryView";
import { ErrorState, Loading } from "@/components/States";
import { card, chip } from "@/components/ui";
import { useAuth } from "@/hooks/useAuth";
import { usePlanner } from "@/hooks/usePlanner";
import { useSpotFavorites } from "@/hooks/useSpotFavorites";
import { useTrips } from "@/hooks/useTrips";
import { planner } from "@/lib/i18n/planner";
import { trips } from "@/lib/i18n/trips";
import { useT } from "@/lib/i18n/useLang";
import { canSaveTrip, tripTitle } from "@/lib/trips";
import type { PlanInclude, PlanRequest, PlanResponse } from "@/lib/types";

// 값(value)은 서버로 보내는 한국어 그대로, 화면에 보이는 이름(labelKey)만 번역합니다.
const COMPANIONS = [
  { value: "혼자", labelKey: "compAlone" },
  { value: "친구", labelKey: "compFriends" },
  { value: "연인", labelKey: "compCouple" },
  { value: "아이와", labelKey: "compKids" },
  { value: "부모님", labelKey: "compParents" },
] as const;
// 내 주제(제주 술 · 특산품)를 일정에 넣는 선택 칸. 서버가 DB 의 양조장 · 시장만 넣습니다.
const INCLUDES: { value: PlanInclude; labelKey: "includeBrewery" | "includeSeason" }[] = [
  { value: "brewery", labelKey: "includeBrewery" },
  { value: "season", labelKey: "includeSeason" },
];
const EXAMPLES = ["ex1", "ex2", "ex3"] as const;

// useSearchParams 는 Suspense 안에서 써야 빌드(미리 그리기)가 됩니다.
export default function PlannerPage() {
  return (
    <Suspense>
      <PlannerForm />
    </Suspense>
  );
}

function PlannerForm() {
  const t = useT(planner);
  const [message, setMessage] = useState("");
  const [days, setDays] = useState<PlanRequest["days"]>(2);
  const [companions, setCompanions] = useState("");
  const [startDate, setStartDate] = useState("");
  const [include, setInclude] = useState<PlanInclude[]>([]);
  const { result, error, loading, submit } = usePlanner();
  // "찜한 곳으로 일정 짜기": /favorites 의 버튼이 ?favorites=1 로 넘어옵니다. 로그인했을 때만 켤 수 있습니다.
  const auth = useAuth();
  const favorites = useSpotFavorites(auth.session?.access_token ?? null);
  const [onlyFavorites, setOnlyFavorites] = useState(useSearchParams().get("favorites") === "1");
  const useFavorites = onlyFavorites && favorites.spots.length > 0;

  function makePlan(event?: FormEvent) {
    event?.preventDefault();
    const request: PlanRequest = { message: message.trim(), days };
    if (companions) request.companions = companions;
    if (startDate) request.start_date = startDate;
    if (include.length) request.include = include;
    if (useFavorites) request.spot_ids = favorites.spots.slice(0, 30).map((spot) => spot.id);
    void submit(request);
  }

  return (
    <div className="mx-auto max-w-3xl space-y-6">
      <header className="rounded-card border border-primary/15 bg-gradient-to-br from-primary-soft to-surface p-6 sm:p-8">
        <div className="mb-3 inline-flex items-center gap-2 rounded-pill bg-primary/10 px-3 py-1 text-sm font-semibold text-primary-dark">
          <Sparkles size={16} aria-hidden="true" />
          {t("badge")}
        </div>
        <h1 className="text-2xl font-extrabold sm:text-3xl">{t("title")}</h1>
        <p className="mt-2 text-sm leading-relaxed text-muted">
          {t("subtitle")}
        </p>
      </header>

      <form onSubmit={makePlan} className={`${card} space-y-5 p-5 sm:p-6`}>
        <label className="block space-y-2">
          <span className="font-bold">{t("qTrip")}</span>
          <textarea
            required
            minLength={1}
            maxLength={500}
            value={message}
            onChange={(event) => setMessage(event.target.value)}
            placeholder={t("placeholder")}
            className="min-h-28 w-full resize-y rounded-card border border-line bg-surface p-4 text-sm outline-none transition focus:border-secondary"
          />
          <span className="block text-right text-xs text-muted">{message.length}/500</span>
        </label>

        <div className="space-y-2">
          <p className="font-bold">{t("qDays")}</p>
          <div className="flex gap-2" role="group" aria-label={t("daysGroup")}>
            {([1, 2, 3] as const).map((count) => (
              <button
                key={count}
                type="button"
                aria-pressed={days === count}
                className={chip(days === count)}
                onClick={() => setDays(count)}
              >
                {t("daysUnit", { n: count })}
              </button>
            ))}
          </div>
        </div>

        <div className="space-y-2">
          <p className="font-bold">{t("qWith")} <span className="font-normal text-muted">{t("optional")}</span></p>
          <div className="flex flex-wrap gap-2" role="group" aria-label={t("withGroup")}>
            {COMPANIONS.map((person) => (
              <button
                key={person.value}
                type="button"
                aria-pressed={companions === person.value}
                className={chip(companions === person.value)}
                onClick={() => setCompanions(companions === person.value ? "" : person.value)}
              >
                {t(person.labelKey)}
              </button>
            ))}
          </div>
        </div>

        <div className="space-y-2">
          <p className="font-bold">{t("qInclude")} <span className="font-normal text-muted">{t("optional")}</span></p>
          <div className="flex flex-wrap gap-2" role="group" aria-label={t("includeGroup")}>
            {INCLUDES.map((option) => {
              const on = include.includes(option.value);
              return (
                <button
                  key={option.value}
                  type="button"
                  aria-pressed={on}
                  className={chip(on)}
                  onClick={() => setInclude(on ? include.filter((v) => v !== option.value) : [...include, option.value])}
                >
                  {t(option.labelKey)}
                </button>
              );
            })}
          </div>
          {include.includes("brewery") && (
            <p className="text-xs text-muted">{t("breweryNote")}</p>
          )}
        </div>

        {auth.ready && auth.configured && (
          <div className="space-y-2">
            {auth.session ? (
              favorites.loading ? null : favorites.spots.length > 0 ? (
                <button
                  type="button"
                  aria-pressed={onlyFavorites}
                  className={chip(onlyFavorites)}
                  onClick={() => setOnlyFavorites(!onlyFavorites)}
                >
                  {t("onlyFav", { n: favorites.spots.length })}
                </button>
              ) : (
                onlyFavorites && <p className="text-sm text-muted">{t("onlyFavEmpty")}</p>
              )
            ) : (
              onlyFavorites && <p className="text-sm text-muted">{t("onlyFavLogin")}</p>
            )}
          </div>
        )}

        <label className="block space-y-2">
          <span className="flex items-center gap-2 font-bold">
            <CalendarDays size={17} aria-hidden="true" />
            {t("startDate")} <span className="font-normal text-muted">{t("optional")}</span>
          </span>
          <input
            type="date"
            value={startDate}
            onChange={(event) => setStartDate(event.target.value)}
            className="rounded-pill border border-line bg-surface px-4 py-2 text-sm"
          />
        </label>

        <button
          type="submit"
          disabled={loading || !message.trim() || (onlyFavorites && favorites.loading)}
          className="flex w-full items-center justify-center gap-2 rounded-pill bg-primary px-5 py-3 font-bold text-white transition hover:bg-primary-dark disabled:cursor-not-allowed disabled:opacity-50"
        >
          <Sparkles size={18} aria-hidden="true" />
          {loading ? t("submitting") : t("submit")}
        </button>
      </form>

      {!result && !loading && !error && (
        <section className={`${card} space-y-3 p-5`}>
          <h2 className="font-bold">{t("examplesTitle")}</h2>
          <div className="flex flex-wrap gap-2">
            {EXAMPLES.map((example) => (
              <button key={example} type="button" className={chip(false)} onClick={() => setMessage(t(example))}>
                {t(example)}
              </button>
            ))}
          </div>
        </section>
      )}

      {loading && <Loading text={t("planning")} />}
      {error && <ErrorState message={error} onRetry={() => makePlan()} />}
      {result && (
        <section aria-live="polite" className="space-y-4">
          <div className={`${card} space-y-3 p-5`}>
            <div className="flex flex-wrap items-center justify-between gap-2">
              <h2 className="text-lg font-extrabold">{t("itinerary")}</h2>
              <span className={chip(false)}>{result.mode === "ai" ? t("modeAi") : t("modeSimple")}</span>
            </div>
            <p className="text-sm leading-relaxed">{result.answer}</p>
          </div>

          <ItineraryView itinerary={result.itinerary} />
          <SaveTrip key={result.answer} message={message} days={days} result={result} />
        </section>
      )}
    </div>
  );
}

// "이 일정 저장": 로그인했으면 저장 버튼, 아니면 로그인 안내. 새 결과가 오면(key) 처음 상태로 돌아갑니다.
function SaveTrip({ message, days, result }: { message: string; days: number; result: PlanResponse }) {
  const tt = useT(trips);
  const auth = useAuth();
  const trip = useTrips(auth.session?.access_token ?? null);
  if (!auth.ready || !auth.configured || !canSaveTrip(result.itinerary)) return null;
  if (!auth.session) {
    return (
      <div className={`${card} flex flex-wrap items-center justify-between gap-3 p-4 text-sm`}>
        <p className="text-muted">{tt("loginToSave")}</p>
        <button type="button" className="font-semibold text-primary underline" onClick={() => void auth.signInWithGoogle("/planner")}>
          {tt("goLogin")}
        </button>
      </div>
    );
  }
  return (
    <div className={`${card} flex flex-wrap items-center gap-3 p-4`}>
      {trip.savedId === null ? (
        <button
          type="button"
          disabled={trip.busy}
          onClick={() => void trip.save(tripTitle(message, tt("fallbackTitle", { days })), result.itinerary)}
          className="inline-flex items-center gap-2 rounded-pill bg-primary px-5 py-2.5 text-sm font-bold text-white hover:bg-primary-dark disabled:opacity-50"
        >
          <Bookmark size={16} aria-hidden="true" />
          {trip.busy ? tt("saving") : tt("save")}
        </button>
      ) : (
        <Link href="/trips" className="inline-flex items-center gap-2 rounded-pill border border-primary px-5 py-2.5 text-sm font-bold text-primary hover:bg-primary-soft">
          <Bookmark size={16} aria-hidden="true" />
          {tt("goList")}
        </Link>
      )}
      {trip.notice && <p role="status" className="text-sm text-secondary">{trip.notice}</p>}
      {trip.error && <p role="alert" className="text-sm text-primary-dark">{trip.error}</p>}
    </div>
  );
}
