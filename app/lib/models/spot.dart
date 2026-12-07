/// 관광지 한 곳. 서버 `Spot` 모양(docs/api.md)과 1:1 로 맞춥니다.
class Spot {
  final int id;
  final String title;
  final String category;
  final String area;
  final String address;
  // 위치 좌표는 탐색 화면의 지도 마커에 씁니다.
  final double? lat;
  final double? lng;
  final String? imageUrl; // 없을 수 있음 → 화면에서 대체 그림
  final String? imageCredit; // 사진 저작자·라이선스. 있으면 상세에서 반드시 표시
  final String? imageSourceUrl; // 사진 원본 설명 쪽 주소(앱은 링크를 열 패키지를 쓰지 않아 보관만)
  final String overview;
  final String oneLiner;
  final List<String> themeTags;
  final bool indoor;

  const Spot({
    required this.id,
    required this.title,
    required this.category,
    required this.area,
    required this.address,
    required this.lat,
    required this.lng,
    required this.imageUrl,
    this.imageCredit,
    this.imageSourceUrl,
    required this.overview,
    required this.oneLiner,
    required this.themeTags,
    required this.indoor,
  });

  factory Spot.fromJson(Map<String, dynamic> json) {
    return Spot(
      id: json['id'] as int,
      title: json['title'] as String,
      category: (json['category'] ?? '') as String,
      area: (json['area'] ?? '') as String,
      address: (json['address'] ?? '') as String,
      // 서버가 정수(33)로 줄 수도 있어서 num 으로 받아 double 로 바꿉니다.
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      imageUrl: json['image_url'] as String?,
      imageCredit: json['image_credit'] as String?,
      imageSourceUrl: json['image_source_url'] as String?,
      overview: (json['overview'] ?? '') as String,
      oneLiner: (json['one_liner'] ?? '') as String,
      themeTags: ((json['theme_tags'] ?? const []) as List).cast<String>(),
      indoor: (json['indoor'] ?? false) as bool,
    );
  }
}

/// 관광지 목록의 한 쪽(커서 방식). [nextCursor] 가 null 이면 끝입니다. [total] 은 조건에 맞는 전체 개수.
class SpotPage {
  final List<Spot> items;
  final int total;
  final String? nextCursor;

  const SpotPage({required this.items, required this.total, required this.nextCursor});
}
