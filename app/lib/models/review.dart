// 관광지 후기의 응답 모양. docs/api.md 의 "관광지 후기" 절, 웹의 lib/types.ts 와 1:1 입니다.

/// 후기 한 개. 이메일 · 사용자 ID 는 오지 않고, [author] 는 사용자마다 늘 같은 익명 이름입니다.
class Review {
  final int id;
  final String author;
  final int rating;
  final String body;
  final String createdAt;

  const Review({required this.id, required this.author, required this.rating, required this.body, required this.createdAt});

  factory Review.fromJson(Map<String, dynamic> json) => Review(
    id: (json['id'] as num).toInt(),
    author: json['author'] as String,
    rating: (json['rating'] as num).toInt(),
    body: json['body'] as String,
    createdAt: (json['created_at'] ?? '') as String,
  );

  /// "2026-12-03T01:02:03+00:00" → "2026-12-03"
  String get date => createdAt.length >= 10 ? createdAt.substring(0, 10) : createdAt;
}

/// 내 후기. 관리자가 숨겼으면 [hidden] 이 true (나에게만 보입니다).
class MyReview extends Review {
  final bool hidden;

  const MyReview({
    required super.id,
    required super.author,
    required super.rating,
    required super.body,
    required super.createdAt,
    this.hidden = false,
  });

  factory MyReview.fromJson(Map<String, dynamic> json) => MyReview(
    id: (json['id'] as num).toInt(),
    author: json['author'] as String,
    rating: (json['rating'] as num).toInt(),
    body: json['body'] as String,
    createdAt: (json['created_at'] ?? '') as String,
    hidden: (json['hidden'] ?? false) as bool,
  );
}

/// 후기 목록 한 쪽. [average] 는 후기가 없으면 null, [nextCursor] 가 null 이면 끝.
class ReviewPage {
  final List<Review> items;
  final int total;
  final double? average;
  final String? nextCursor;

  const ReviewPage({required this.items, required this.total, this.average, this.nextCursor});

  factory ReviewPage.fromJson(Map<String, dynamic> json) => ReviewPage(
    items: (json['items'] as List).map((e) => Review.fromJson(e as Map<String, dynamic>)).toList(),
    total: (json['total'] as num).toInt(),
    average: (json['average'] as num?)?.toDouble(),
    nextCursor: json['next_cursor'] as String?,
  );
}
