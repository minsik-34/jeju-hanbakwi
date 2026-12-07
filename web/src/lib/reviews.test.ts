import { describe, expect, it } from "vitest";
import { averageText, reviewDate, reviewProblem, REVIEW_MAX, starsText } from "./reviews";

describe("reviewProblem", () => {
  it("별점이 없거나 범위 밖이면 noRating", () => {
    expect(reviewProblem(0, "좋아요")).toBe("noRating");
    expect(reviewProblem(6, "좋아요")).toBe("noRating");
  });
  it("공백뿐인 글은 noBody", () => {
    expect(reviewProblem(5, "   ")).toBe("noBody");
  });
  it("200자까지 되고 넘으면 tooLong (앞뒤 공백은 세지 않음)", () => {
    expect(reviewProblem(5, "가".repeat(REVIEW_MAX))).toBeNull();
    expect(reviewProblem(5, ` ${"가".repeat(REVIEW_MAX)} `)).toBeNull();
    expect(reviewProblem(5, "가".repeat(REVIEW_MAX + 1))).toBe("tooLong");
  });
  it("정상이면 null", () => {
    expect(reviewProblem(1, "별로")).toBeNull();
  });
});

describe("표시 도우미", () => {
  it("별 글자", () => {
    expect(starsText(4)).toBe("★★★★☆");
    expect(starsText(5)).toBe("★★★★★");
  });
  it("평균은 한 자리, 없으면 null", () => {
    expect(averageText(4.25)).toBe("4.3");
    expect(averageText(3)).toBe("3.0");
    expect(averageText(null)).toBeNull();
  });
  it("날짜만 자름", () => {
    expect(reviewDate("2026-12-03T01:02:03+00:00")).toBe("2026-12-03");
  });
});
