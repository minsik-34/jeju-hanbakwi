// 후기 입력 규칙(화면용). 서버도 같은 규칙으로 다시 확인합니다(별점 1~5, 글 1~200자). 웹의 lib/reviews.ts 와 같습니다.
const int kReviewMax = 200;

enum ReviewProblem { noRating, noBody, tooLong }

/// 문제가 없으면 null. 글자 수는 앞뒤 공백을 뺀 길이로 셉니다(서버도 공백을 자름).
ReviewProblem? reviewProblem(int rating, String body) {
  final text = body.trim();
  if (rating < 1 || rating > 5) return ReviewProblem.noRating;
  if (text.isEmpty) return ReviewProblem.noBody;
  if (text.length > kReviewMax) return ReviewProblem.tooLong;
  return null;
}

/// 평균 별점: 한 자리까지 ("4.3"), 후기가 없으면 null
String? averageText(double? average) => average?.toStringAsFixed(1);
