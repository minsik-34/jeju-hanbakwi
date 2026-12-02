// 내 주제(제주 술 · 특산품) 화면의 순수 함수. 웹의 web/src/lib/local.ts 와 같은 결과를 냅니다.

import 'models/local.dart';

const months = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];

/// 한국 시간 기준 이번 달(1~12).
/// 기기 시간대가 한국이 아니어도(에뮬레이터 기본값은 UTC) 같은 달이 나오도록 UTC 에 9시간을 더합니다.
int currentMonth([DateTime? now]) => (now ?? DateTime.now()).toUtc().add(const Duration(hours: 9)).month;

/// [12, 1, 2] → "12 · 1 · 2월". 열두 달 모두면 "연중". 비면 빈 글자.
String formatMonths(List<int> list) {
  if (list.isEmpty) return '';
  if (months.every(list.contains)) return '연중';
  return '${list.join(' · ')}월';
}

/// 그 술을 빚는 양조장만. 술을 고르지 않았으면(빈 글자) 전부.
List<Brewery> breweriesFor(List<Brewery> breweries, String drink) {
  if (drink.isEmpty) return breweries;
  return breweries.where((b) => b.drinks.contains(drink)).toList();
}
