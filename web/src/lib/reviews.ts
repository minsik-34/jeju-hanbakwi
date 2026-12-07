// 후기 입력 규칙(화면용). 서버도 같은 규칙으로 다시 확인합니다(별점 1~5, 글 1~200자).
export const REVIEW_MAX = 200;

export type ReviewProblem = "noRating" | "noBody" | "tooLong";

/** 문제가 없으면 null. 글자 수는 앞뒤 공백을 뺀 길이로 셉니다(서버도 공백을 자름). */
export function reviewProblem(rating: number, body: string): ReviewProblem | null {
  const text = body.trim();
  if (rating < 1 || rating > 5) return "noRating";
  if (text.length === 0) return "noBody";
  if (text.length > REVIEW_MAX) return "tooLong";
  return null;
}

/** 4 → "★★★★☆" (목록 줄에서 쓰는 모양) */
export const starsText = (rating: number) => "★".repeat(rating) + "☆".repeat(Math.max(0, 5 - rating));

/** 평균 별점: 한 자리까지 ("4.3"), 후기가 없으면 null */
export const averageText = (average: number | null) => (average === null ? null : average.toFixed(1));

/** "2026-12-03T01:02:03+00:00" → "2026-12-03" */
export const reviewDate = (iso: string) => iso.slice(0, 10);
