import 'spot.dart';

class PlanItem {
  const PlanItem({
    required this.time,
    required this.spotId,
    required this.title,
    required this.reason,
  });

  final String time;
  final int spotId;
  final String title;
  final String reason;

  factory PlanItem.fromJson(Map<String, dynamic> json) => PlanItem(
    time: json['time'] as String,
    spotId: json['spot_id'] as int,
    title: json['title'] as String,
    reason: json['reason'] as String,
  );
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
