"use client";

// 일정(날짜별 카드). AI 플래너 결과와 "내 일정"이 같은 모양으로 보이도록 함께 씁니다.
import Link from "next/link";
import { CalendarDays, Clock3 } from "lucide-react";
import { card } from "@/components/ui";
import { itineraryHref } from "@/lib/format";
import { planner } from "@/lib/i18n/planner";
import { useT } from "@/lib/i18n/useLang";
import type { ItineraryDay } from "@/lib/types";

// 일정 시간대 값("오전" 등)은 서버 데이터라 그대로 두고, 보이는 글만 번역합니다.
const TIME_KEYS = { 오전: "timeMorning", 점심: "timeLunch", 오후: "timeAfternoon", 저녁: "timeEvening" } as const;

export function ItineraryView({ itinerary }: { itinerary: ItineraryDay[] }) {
  const t = useT(planner);
  return (
    <>
      {itinerary.map((day) => (
        <article key={day.day} className={`${card} overflow-hidden`}>
          <header className="flex items-center gap-2 border-b border-line bg-sand px-5 py-3">
            <CalendarDays size={17} className="text-primary" aria-hidden="true" />
            <h3 className="font-bold">{t("dayN", { n: day.day })}</h3>
            {day.date && <span className="text-sm text-muted">{formatDate(day.date, t)}</span>}
            {day.weather && <span className="ml-auto text-sm text-muted">{day.weather}</span>}
          </header>
          <ol className="divide-y divide-line px-5">
            {day.items.map((item) => (
              <li key={`${day.day}-${item.kind ?? "spot"}-${item.spot_id ?? item.brewery_id}`} className="flex gap-3 py-4">
                <div className="flex w-16 shrink-0 items-start gap-1 pt-0.5 text-xs font-semibold text-secondary">
                  <Clock3 size={14} aria-hidden="true" />
                  {item.time in TIME_KEYS ? t(TIME_KEYS[item.time as keyof typeof TIME_KEYS]) : item.time}
                </div>
                <div className="min-w-0 space-y-1">
                  <Link href={itineraryHref(item)} className="font-bold hover:text-primary">
                    {item.kind === "brewery" && "🍶 "}
                    {item.title}
                  </Link>
                  <p className="text-sm leading-relaxed text-muted">{item.reason}</p>
                </div>
              </li>
            ))}
            {day.items.length === 0 && <li className="py-4 text-sm text-muted">{t("noPlaces")}</li>}
          </ol>
        </article>
      ))}
    </>
  );
}

function formatDate(value: string, t: (key: "dateFmt", params: Record<string, string | number>) => string) {
  const [year, month, day] = value.split("-");
  return t("dateFmt", { year, month: Number(month), day: Number(day) });
}
