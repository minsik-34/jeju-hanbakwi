import 'spot.dart';

class PlanItem {
  const PlanItem({
    required this.time,
    required this.spotId,
    required this.title,
    required this.reason,
    this.kind = 'spot',
    this.breweryId,
  });

  final String time;
  // 양조장 줄(kind == 'brewery')은 관광지가 아니라 spotId 가 없고 breweryId 가 있습니다.
  final int? spotId;
  final String title;
  final String reason;
  final String kind;
  final String? breweryId;

  bool get isBrewery => kind == 'brewery';

  factory PlanItem.fromJson(Map<String, dynamic> json) => PlanItem(
    time: json['time'] as String,
    spotId: json['spot_id'] as int?,
    title: json['title'] as String,
    reason: json['reason'] as String,
    // 예전에 저장한 일정에는 kind 가 없어서 관광지로 봅니다.
    kind: json['kind'] as String? ?? 'spot',
    breweryId: json['brewery_id'] as String?,
  );

  /// 일정 저장(POST /me/trips) 때 서버로 보내는 모양.
  Map<String, dynamic> toJson() => {
    'time': time,
    'kind': kind,
    'spot_id': spotId,
    'brewery_id': breweryId,
    'title': title,
    'reason': reason,
  };
}

class PlanDay {
  const PlanDay({
    required this.day,
    required this.date,
    required this.weather,
    required this.items,
  });

  final int day;
  final String? date;
  final String? weather;
  final List<PlanItem> items;

  factory PlanDay.fromJson(Map<String, dynamic> json) => PlanDay(
    day: json['day'] as int,
    date: json['date'] as String?,
    weather: json['weather'] as String?,
    items: (json['items'] as List)
        .map((item) => PlanItem.fromJson(item as Map<String, dynamic>))
        .toList(),
  );

  Map<String, dynamic> toJson() => {
    'day': day,
    'date': date,
    'weather': weather,
    'items': [for (final item in items) item.toJson()],
  };
}

/// 저장한 일정(GET · POST /me/trips).
class SavedTrip {
  const SavedTrip({required this.id, required this.title, required this.itinerary, required this.createdAt});

  final int id;
  final String title;
  final List<PlanDay> itinerary;
  final String createdAt;

  factory SavedTrip.fromJson(Map<String, dynamic> json) => SavedTrip(
    id: json['id'] as int,
    title: json['title'] as String,
    itinerary: [for (final day in json['itinerary'] as List) PlanDay.fromJson(day as Map<String, dynamic>)],
    createdAt: json['created_at'] as String,
  );
}

class PlanResult {
  const PlanResult({
    required this.mode,
    required this.answer,
    required this.itinerary,
    required this.sources,
  });

  final String mode;
  final String answer;
  final List<PlanDay> itinerary;
  final List<Spot> sources;

  factory PlanResult.fromJson(Map<String, dynamic> json) => PlanResult(
    mode: json['mode'] as String,
    answer: json['answer'] as String,
    itinerary: (json['itinerary'] as List)
        .map((day) => PlanDay.fromJson(day as Map<String, dynamic>))
        .toList(),
    sources: (json['sources'] as List)
        .map((spot) => Spot.fromJson(spot as Map<String, dynamic>))
        .toList(),
  );
}
