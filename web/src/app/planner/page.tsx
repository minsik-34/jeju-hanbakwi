"use client";

import { useState, type FormEvent } from "react";
import Link from "next/link";
import { CalendarDays, Clock3, Sparkles } from "lucide-react";
import { ErrorState, Loading } from "@/components/States";
import { card, chip } from "@/components/ui";
import { usePlanner } from "@/hooks/usePlanner";
import { itineraryHref } from "@/lib/format";
import type { PlanInclude, PlanRequest } from "@/lib/types";

const COMPANIONS = ["혼자", "친구", "연인", "아이와", "부모님"];
// 내 주제(제주 술 · 특산품)를 일정에 넣는 선택 칸. 서버가 DB 의 양조장 · 시장만 넣습니다.
const INCLUDES: { value: PlanInclude; label: string }[] = [
  { value: "brewery", label: "🍶 양조장 들르기" },
  { value: "season", label: "🍊 제철 특산품 맛보기" },
];
const EXAMPLES = ["비 오는 날 실내 위주", "부모님과 많이 걷지 않는 코스", "아이와 바다·체험 여행"];

export default function PlannerPage() {
  const [message, setMessage] = useState("");
  const [days, setDays] = useState<PlanRequest["days"]>(2);
  const [companions, setCompanions] = useState("");
  const [startDate, setStartDate] = useState("");
  const [include, setInclude] = useState<PlanInclude[]>([]);
  const { result, error, loading, submit } = usePlanner();

  function makePlan(event?: FormEvent) {
    event?.preventDefault();
    const request: PlanRequest = { message: message.trim(), days };
    if (companions) request.companions = companions;
    if (startDate) request.start_date = startDate;
    if (include.length) request.include = include;
    void submit(request);
  }

  return (
    <div className="mx-auto max-w-3xl space-y-6">
      <header className="rounded-card border border-primary/15 bg-gradient-to-br from-primary-soft to-surface p-6 sm:p-8">
        <div className="mb-3 inline-flex items-center gap-2 rounded-pill bg-primary/10 px-3 py-1 text-sm font-semibold text-primary-dark">
          <Sparkles size={16} aria-hidden="true" />
          제주 여행 길잡이
        </div>
        <h1 className="text-2xl font-extrabold sm:text-3xl">AI 플래너</h1>
        <p className="mt-2 text-sm leading-relaxed text-muted">
          원하는 여행을 적으면 제주에 등록된 장소만 골라 일정을 만들어 드려요.
        </p>
      </header>

      <form onSubmit={makePlan} className={`${card} space-y-5 p-5 sm:p-6`}>
        <label className="block space-y-2">
          <span className="font-bold">어떤 여행을 원하세요?</span>
          <textarea
            required
            minLength={1}
            maxLength={500}
            value={message}
            onChange={(event) => setMessage(event.target.value)}
            placeholder="예: 부모님과 2박 3일, 많이 걷지 않고 바다를 보고 싶어요"
            className="min-h-28 w-full resize-y rounded-card border border-line bg-surface p-4 text-sm outline-none transition focus:border-secondary"
          />
          <span className="block text-right text-xs text-muted">{message.length}/500</span>
        </label>

        <div className="space-y-2">
          <p className="font-bold">며칠 일정인가요?</p>
          <div className="flex gap-2" role="group" aria-label="여행 일수">
            {([1, 2, 3] as const).map((count) => (
              <button
                key={count}
                type="button"
                aria-pressed={days === count}
                className={chip(days === count)}
                onClick={() => setDays(count)}
              >
                {count}일
              </button>
            ))}
          </div>
        </div>

        <div className="space-y-2">
          <p className="font-bold">누구와 가나요? <span className="font-normal text-muted">선택</span></p>
          <div className="flex flex-wrap gap-2" role="group" aria-label="동행">
            {COMPANIONS.map((person) => (
              <button
                key={person}
                type="button"
                aria-pressed={companions === person}
                className={chip(companions === person)}
                onClick={() => setCompanions(companions === person ? "" : person)}
              >
                {person}
              </button>
            ))}
          </div>
        </div>

        <div className="space-y-2">
          <p className="font-bold">술 · 특산품도 넣을까요? <span className="font-normal text-muted">선택</span></p>
          <div className="flex flex-wrap gap-2" role="group" aria-label="술 · 특산품 넣기">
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
                  {option.label}
                </button>
              );
            })}
          </div>
          {include.includes("brewery") && (
            <p className="text-xs text-muted">방문 · 시음 여부는 가기 전에 확인하고, 술을 마신 날에는 운전하지 마세요.</p>
          )}
        </div>

        <label className="block space-y-2">
          <span className="flex items-center gap-2 font-bold">
            <CalendarDays size={17} aria-hidden="true" />
            시작 날짜 <span className="font-normal text-muted">선택</span>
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
          disabled={loading || !message.trim()}
          className="flex w-full items-center justify-center gap-2 rounded-pill bg-primary px-5 py-3 font-bold text-white transition hover:bg-primary-dark disabled:cursor-not-allowed disabled:opacity-50"
        >
          <Sparkles size={18} aria-hidden="true" />
          {loading ? "일정을 만드는 중..." : "일정 만들기"}
        </button>
      </form>

      {!result && !loading && !error && (
        <section className={`${card} space-y-3 p-5`}>
          <h2 className="font-bold">이런 식으로 부탁해 보세요</h2>
          <div className="flex flex-wrap gap-2">
            {EXAMPLES.map((example) => (
              <button key={example} type="button" className={chip(false)} onClick={() => setMessage(example)}>
                {example}
              </button>
            ))}
          </div>
        </section>
      )}

      {loading && <Loading text="제주 여행 일정을 짜고 있어요..." />}
      {error && <ErrorState message={error} onRetry={() => makePlan()} />}
      {result && (
        <section aria-live="polite" className="space-y-4">
          <div className={`${card} space-y-3 p-5`}>
            <div className="flex flex-wrap items-center justify-between gap-2">
              <h2 className="text-lg font-extrabold">여행 일정</h2>
              <span className={chip(false)}>{result.mode === "ai" ? "AI 맞춤 추천" : "간단 추천"}</span>
            </div>
            <p className="text-sm leading-relaxed">{result.answer}</p>
          </div>

          {result.itinerary.map((day) => (
            <article key={day.day} className={`${card} overflow-hidden`}>
              <header className="flex items-center gap-2 border-b border-line bg-sand px-5 py-3">
                <CalendarDays size={17} className="text-primary" aria-hidden="true" />
                <h3 className="font-bold">{day.day}일 차</h3>
                {day.date && <span className="text-sm text-muted">{formatDate(day.date)}</span>}
                {day.weather && <span className="ml-auto text-sm text-muted">{day.weather}</span>}
              </header>
              <ol className="divide-y divide-line px-5">
                {day.items.map((item) => (
                  <li key={`${day.day}-${item.kind ?? "spot"}-${item.spot_id ?? item.brewery_id}`} className="flex gap-3 py-4">
                    <div className="flex w-16 shrink-0 items-start gap-1 pt-0.5 text-xs font-semibold text-secondary">
                      <Clock3 size={14} aria-hidden="true" />
                      {item.time}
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
                {day.items.length === 0 && <li className="py-4 text-sm text-muted">등록된 장소가 없어요.</li>}
              </ol>
            </article>
          ))}
        </section>
      )}
    </div>
  );
}

function formatDate(value: string) {
  const [year, month, day] = value.split("-");
  return `${year}년 ${Number(month)}월 ${Number(day)}일`;
}
