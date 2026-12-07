// 저장한 일정의 순수 함수(웹의 lib/trips.ts 와 같습니다). 화면 없이 테스트합니다.
import 'models/plan.dart';

const _titleMax = 40; // 서버의 제목 길이 제한과 같게

/// 플래너에 적은 글을 일정 제목으로. 줄바꿈 · 겹친 빈칸은 하나로, 40자를 넘으면 자르고 "…".
String tripTitle(String message, String fallback) {
  final text = message.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).join(' ');
  if (text.isEmpty) return fallback;
  final chars = text.runes.toList();
  return chars.length <= _titleMax ? text : '${String.fromCharCodes(chars.take(_titleMax - 1))}…';
}

/// 일정 속 장소 수(관광지 · 양조장 모두).
int tripPlaceCount(List<PlanDay> itinerary) => itinerary.fold(0, (sum, day) => sum + day.items.length);

/// 저장할 수 있는 일정인지: 장소가 하나라도 있어야 합니다(서버도 빈 일정은 422).
bool canSaveTrip(List<PlanDay>? itinerary) => itinerary != null && tripPlaceCount(itinerary) > 0;
