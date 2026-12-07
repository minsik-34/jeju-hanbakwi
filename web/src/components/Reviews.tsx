"use client";

// 관광지 후기: 평균 별점 · 목록 · 더 보기 · 쓰기 폼. 불러오는 중 · 없음 · 오류 상태를 모두 보여 줍니다.
import { useState } from "react";
import { Star } from "lucide-react";
import { useAuth } from "@/hooks/useAuth";
import { useReviews } from "@/hooks/useReviews";
import { reviews } from "@/lib/i18n/reviews";
import { useT } from "@/lib/i18n/useLang";
import { averageText, REVIEW_MAX, reviewDate, reviewProblem, starsText } from "@/lib/reviews";
import type { MyReview } from "@/lib/types";
import { Empty, ErrorState, Loading } from "./States";
import { btnOutline, btnPrimary } from "./ui";

export function Reviews({ spotId }: { spotId: string }) {
  const t = useT(reviews);
  const auth = useAuth();
  const token = auth.session?.access_token ?? null;
  const r = useReviews(spotId, token);
  const average = averageText(r.average);

  return (
    <section aria-labelledby="reviews-title" className="space-y-4 border-t border-line pt-6">
      <div className="flex flex-wrap items-baseline gap-3">
        <h2 id="reviews-title" className="text-xl font-bold">
          {t("title")}
        </h2>
        {!r.loading && !r.error && <span className="text-sm text-muted">{t("count", { n: r.total })}</span>}
        {average && (
          <span className="flex items-center gap-1 text-sm font-semibold text-primary">
            <Star size={16} aria-hidden="true" />
            {t("averageLabel", { avg: average })}
          </span>
        )}
      </div>

      {auth.ready && auth.configured && !token && (
        <p role="status" className="rounded-card border border-primary-line bg-primary-soft p-3 text-sm">
          {t("loginNeeded")}{" "}
          <button type="button" className="font-semibold text-primary underline" onClick={() => void auth.signInWithGoogle(`/spots/${spotId}`)}>
            {t("goLogin")}
          </button>
        </p>
      )}
      {token && !r.mineLoading && (
        // 저장하면 내 후기가 바뀌므로 key 로 폼을 새로 그려 입력칸을 서버 값에 맞춥니다.
        <ReviewForm key={r.mine ? `${r.mine.id}:${r.mine.rating}:${r.mine.body}` : "new"} mine={r.mine} r={r} />
      )}

      {r.loading ? (
        <Loading />
      ) : r.error ? (
        <ErrorState message={r.error} onRetry={r.retry} />
      ) : r.items.length === 0 ? (
        <Empty title={t("empty")} hint={t("emptyHint")} />
      ) : (
        <>
          <ul className="space-y-3">
            {r.items.map((item) => (
              <li key={item.id} className="rounded-card border border-line bg-surface p-4">
                <div className="flex flex-wrap items-center gap-2 text-sm">
                  <span className="text-primary" role="img" aria-label={t("star", { n: item.rating })}>
                    {starsText(item.rating)}
                  </span>
                  <span className="font-semibold">{item.author}</span>
                  <span className="text-muted">{reviewDate(item.created_at)}</span>
                </div>
                <p className="mt-2 whitespace-pre-line break-words">{item.body}</p>
              </li>
            ))}
          </ul>
          {r.moreError && (
            <p role="alert" className="text-sm text-primary">
              {r.moreError}
            </p>
          )}
          {r.hasMore && (
            <div className="text-center">
              <button type="button" className={btnOutline} onClick={r.loadMore} disabled={r.loadingMore}>
                {r.loadingMore ? t("loadingMore") : t("more")}
              </button>
            </div>
          )}
        </>
      )}
    </section>
  );
}

function ReviewForm({ mine, r }: { mine: MyReview | null; r: ReturnType<typeof useReviews> }) {
  const t = useT(reviews);
  const [rating, setRating] = useState(mine?.rating ?? 0);
  const [body, setBody] = useState(mine?.body ?? "");
  const [problem, setProblem] = useState<"noRating" | "noBody" | "tooLong" | null>(null);

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    const found = reviewProblem(rating, body);
    setProblem(found);
    if (found) return;
    await r.save(rating, body);
  }

  return (
    <form onSubmit={submit} className="space-y-3 rounded-card border border-line bg-surface p-4" noValidate>
      <h3 className="font-semibold">{mine ? t("formTitleEdit") : t("formTitleNew")}</h3>
      {mine?.hidden && (
        <p role="note" className="text-sm text-muted">
          {t("hiddenNote")}
        </p>
      )}
      <div role="radiogroup" aria-label={t("ratingLabel")} className="flex gap-1">
        {[1, 2, 3, 4, 5].map((n) => (
          <button
            key={n}
            type="button"
            role="radio"
            aria-checked={rating === n}
            aria-label={t("star", { n })}
            onClick={() => setRating(n)}
            className={`text-2xl leading-none ${n <= rating ? "text-primary" : "text-line"}`}
          >
            ★
          </button>
        ))}
      </div>
      <label className="block text-sm font-medium">
        {t("bodyLabel")}
        <textarea
          value={body}
          onChange={(e) => setBody(e.target.value)}
          maxLength={REVIEW_MAX + 50}
          rows={3}
          placeholder={t("bodyPlaceholder")}
          className="mt-1 w-full rounded-card border border-line bg-white p-3 text-base"
        />
      </label>
      <p className="text-right text-xs text-muted">
        {body.trim().length}/{REVIEW_MAX}
      </p>
      {(problem || r.saveError) && (
        <p role="alert" className="text-sm text-primary">
          {problem ? t(problem) : r.saveError}
        </p>
      )}
      <div className="flex gap-2">
        <button type="submit" className={btnPrimary} disabled={r.saving}>
          {r.saving ? t("saving") : mine ? t("update") : t("save")}
        </button>
        {mine && (
          <button type="button" className={btnOutline} disabled={r.saving} onClick={() => void r.remove()}>
            {t("remove")}
          </button>
        )}
      </div>
    </form>
  );
}
