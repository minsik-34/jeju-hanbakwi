"use client";

// 제철 달력: 가로 1~12월, 세로 특산품. 제철 달은 색이 칠해지고 이번(고른) 달 열은 강조합니다.
// 달 머리글이나 칸을 누르면 그 달의 제철 목록으로 바꿉니다(onPick). 서버는 /local/products 하나만 부릅니다.
import { useProducts } from "@/hooks/useLocal";
import { inSeason, seasonRows, seasonSpans, sortForMonth } from "@/lib/calendar";
import { local, monthLabel, type LocalKey } from "@/lib/i18n/local";
import { useT } from "@/lib/i18n/useLang";
import { MONTHS } from "@/lib/local";
import { Empty, ErrorState, Loading } from "./States";
import { card } from "./ui";

export function SeasonCalendar({ month, onPick }: { month: number; onPick: (month: number) => void }) {
  const t = useT(local);
  const products = useProducts();
  const label = (m: number) => monthLabel(t, m);

  if (products.loading) return <Loading />;
  if (products.error) return <ErrorState message={products.error} onRetry={products.retry} />;
  const rows = seasonRows(products.data?.items ?? []);
  if (rows.length === 0) return <Empty title={t("nowNone", { month: label(month) })} />;

  const now = inSeason(rows, month);
  const sorted = sortForMonth(rows, month);

  return (
    <section aria-labelledby="calendar" className="space-y-3">
      <h2 id="calendar" className="text-lg font-bold">
        {t("calendarTitle")}
      </h2>
      <p role="status" className="rounded-card bg-primary-soft p-3 text-sm font-medium">
        {now.length > 0
          ? t("nowInSeason", { month: label(month), names: now.map((r) => r.name).join(", ") })
          : t("nowNone", { month: label(month) })}
      </p>
      <p className="text-sm text-muted">{t("calendarHint")}</p>
      <div className={`${card} overflow-x-auto`}>
        <table className="w-full min-w-[640px] border-collapse text-sm">
          <thead>
            <tr>
              <th scope="col" className="sticky left-0 z-10 bg-surface p-2 text-left font-semibold">
                {t("calendarProduct")}
              </th>
              {MONTHS.map((m) => (
                <th key={m} scope="col" className={`p-1 text-center font-semibold ${m === month ? "bg-primary-soft text-primary-dark" : ""}`}>
                  <button type="button" className="w-full rounded px-1 py-1 hover:underline" aria-pressed={m === month} onClick={() => onPick(m)}>
                    {label(m)}
                  </button>
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {sorted.map((row) => {
              const spans = seasonSpans(row.cells);
              return (
                <tr key={row.id} className="border-t border-line">
                  <th scope="row" className="sticky left-0 z-10 bg-surface p-2 text-left font-medium">
                    <span className="block">{row.name}</span>
                    <span className="block text-xs font-normal text-muted">
                      {row.allYear ? t("allYear") : spans.map((s) => (s.from === s.to ? label(s.from) : t("calendarSpan", { from: label(s.from), to: label(s.to) }))).join(" · ")}
                    </span>
                  </th>
                  {row.cells.map((on, i) => {
                    const m = i + 1;
                    const name = on ? ("calendarCell" as LocalKey) : ("calendarCellOff" as LocalKey);
                    return (
                      <td key={m} className={`p-0.5 ${m === month ? "bg-primary-soft/60" : ""}`}>
                        <button
                          type="button"
                          aria-label={t(name, { name: row.name, month: label(m) })}
                          onClick={() => onPick(m)}
                          className={`block h-7 w-full rounded ${on ? "bg-primary" : "bg-sand hover:bg-line"}`}
                        />
                      </td>
                    );
                  })}
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>
    </section>
  );
}
