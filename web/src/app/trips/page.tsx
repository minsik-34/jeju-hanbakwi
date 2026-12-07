"use client";

// 저장한 일정 모아 보기. 로그인해야 볼 수 있습니다. 제목을 누르면 펼쳐집니다.
import Link from "next/link";
import { ChevronDown, Trash2 } from "lucide-react";
import { ItineraryView } from "@/components/ItineraryView";
import { Empty, ErrorState, Loading } from "@/components/States";
import { card } from "@/components/ui";
import { useAuth } from "@/hooks/useAuth";
import { useTrips } from "@/hooks/useTrips";
import { formatSavedAt } from "@/lib/format";
import { trips as tripsDict } from "@/lib/i18n/trips";
import { useT } from "@/lib/i18n/useLang";
import { tripPlaceCount } from "@/lib/trips";

export default function TripsPage() {
  const t = useT(tripsDict);
  const auth = useAuth();
  const my = useTrips(auth.session?.access_token ?? null);

  if (!auth.ready) return <Loading />;
  if (!auth.session) {
    return (
      <div className="flex flex-col items-center gap-3 py-16 text-center">
        <p className="font-semibold">{t("loginNeeded")}</p>
        {auth.configured && (
          <button type="button" className="font-semibold text-primary underline" onClick={() => void auth.signInWithGoogle("/trips")}>
            {t("goLogin")}
          </button>
        )}
      </div>
    );
  }
  return (
    <div className="mx-auto max-w-3xl space-y-6">
      <h1 className="text-2xl font-extrabold">{t("pageTitle")}</h1>
      {my.notice && <p role="status" className="text-sm text-secondary">{my.notice}</p>}
      {my.error && <p role="alert" className="text-sm text-primary-dark">{my.error}</p>}
      {my.loading ? (
        <Loading />
      ) : my.listError ? (
        <ErrorState message={my.listError} onRetry={my.reload} />
      ) : my.trips.length === 0 ? (
        <div className="space-y-3 text-center">
          <Empty title={t("empty")} hint={t("emptyHint")} />
          <Link href="/planner" className="inline-flex rounded-pill bg-primary px-5 py-2.5 text-sm font-bold text-white hover:bg-primary-dark">
            {t("goPlanner")}
          </Link>
        </div>
      ) : (
        <ul className="space-y-4">
          {my.trips.map((trip) => (
            <li key={trip.id}>
              <details className={`${card} group overflow-hidden`}>
                <summary className="flex cursor-pointer list-none items-center gap-3 p-4">
                  <div className="min-w-0 flex-1">
                    <p className="truncate font-bold">{trip.title}</p>
                    <p className="text-sm text-muted">
                      {t("summary", { days: trip.itinerary.length, places: tripPlaceCount(trip.itinerary) })} ·{" "}
                      {t("savedAt", { when: formatSavedAt(trip.created_at) })}
                    </p>
                  </div>
                  <ChevronDown size={18} className="shrink-0 text-muted transition group-open:rotate-180" aria-hidden="true" />
                </summary>
                <div className="space-y-4 border-t border-line bg-sand/40 p-4">
                  <ItineraryView itinerary={trip.itinerary} />
                  <button
                    type="button"
                    disabled={my.busy}
                    onClick={() => {
                      if (window.confirm(t("confirmRemove", { title: trip.title }))) void my.remove(trip.id);
                    }}
                    className="inline-flex items-center gap-1.5 text-sm font-semibold text-primary-dark hover:underline disabled:opacity-50"
                  >
                    <Trash2 size={15} aria-hidden="true" />
                    {t("remove")}
                  </button>
                </div>
              </details>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
