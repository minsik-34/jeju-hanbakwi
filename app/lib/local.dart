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

/// 지도에 꽂을 양조장 핀 하나.
class BreweryPin {
  const BreweryPin({required this.id, required this.name, required this.lat, required this.lng, required this.focused});
  final String id;
  final String name;
  final double lat;
  final double lng;
  final bool focused; // 고른 술을 빚는 곳(지도가 그곳으로 이동)
}

/// 위치 없는 곳은 빼고, 고른 술을 빚는 곳만 focused. 술을 안 골랐으면 모두 focused. (웹의 breweryPins 와 같음)
List<BreweryPin> breweryPins(List<Brewery> breweries, String drink) => [
  for (final b in breweries)
    if (b.lat != null && b.lng != null)
      BreweryPin(id: b.id, name: b.name, lat: b.lat!, lng: b.lng!, focused: drink.isEmpty || b.drinks.contains(drink)),
];

/// 찜 하나를 가리키는 글자. 술과 특산품의 id 가 겹쳐도 헷갈리지 않게 종류를 앞에 붙입니다(웹 lib/local.ts 와 같음).
String favoriteKey(String type, String id) => '$type:$id';

// ---------- 제철 달력 (웹의 web/src/lib/calendar.ts 와 같은 결과) ----------

/// 달력의 한 줄: 특산품 하나의 12칸. cells[0] 은 1월 … cells[11] 은 12월, 제철이면 true.
class SeasonRow {
  const SeasonRow({required this.id, required this.name, required this.kind, required this.cells, required this.allYear});
  final String id;
  final String name;
  final String kind;
  final List<bool> cells;
  final bool allYear;
}

/// 특산품 목록을 달력의 한 줄씩으로. 제철 달이 하나도 없는 것도 빈 줄로 남깁니다(빠뜨리지 않음).
List<SeasonRow> seasonRows(List<Product> products) => [
  for (final p in products)
    () {
      final cells = [for (final m in months) p.months.contains(m)];
      return SeasonRow(id: p.id, name: p.name, kind: p.kind, cells: cells, allYear: cells.every((c) => c));
    }(),
];

/// 그 달이 제철인 줄. 연중(열두 달 내내)은 "이번 달 제철" 요약에서 뺍니다.
List<SeasonRow> inSeason(List<SeasonRow> rows, int month) => [
  for (final r in rows)
    if (r.cells[month - 1] && !r.allYear) r,
];

/// 그 달 제철인 줄을 위로(나머지는 원래 순서 그대로). 원래 목록은 바꾸지 않습니다.
List<SeasonRow> sortForMonth(List<SeasonRow> rows, int month) => [
  ...inSeason(rows, month),
  for (final r in rows)
    if (!(r.cells[month - 1] && !r.allYear)) r,
];

/// 제철이 이어지는 달을 한 구간으로 묶음. [12, 1, 2] 처럼 해를 넘는 겨울도 한 구간. 열두 달 내내거나 비면 빈 목록.
List<({int from, int to})> seasonSpans(List<bool> cells) {
  if (cells.every((c) => c) || !cells.any((c) => c)) return const [];
  final start = cells.indexOf(false); // 쉬는 달부터 돌아가며 훑어 12월→1월 이음을 한 구간으로 봅니다.
  final spans = <({int from, int to})>[];
  int? from;
  for (var i = 1; i <= 12; i++) {
    final idx = (start + i) % 12;
    if (cells[idx]) {
      from ??= idx + 1;
    } else if (from != null) {
      spans.add((from: from, to: (idx + 11) % 12 + 1));
      from = null;
    }
  }
  return spans;
}
