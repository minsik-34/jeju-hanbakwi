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

// ---------- 술 · 안주 페어링 (웹의 web/src/lib/pairing.ts 와 같은 결과) ----------
// 술의 안주 글자("옥돔구이")를 특산품("옥돔")과 이어 줍니다. 서버는 안주를 자유 글자로 주므로 이름이 들어 있는지 보는 근사이고,
// 틀린 곳은 foodAliases 에 한 줄 더하면 됩니다.

/// 안주 글자가 특산품 이름을 담고 있지 않지만 같은 재료인 경우(빙떡은 메밀, 몸국은 모자반 …).
const foodAliases = {'빙떡': '메밀', '몸국': '모자반', '돔베고기': '흑돼지'};

String _squash(String text) => text.replaceAll(RegExp(r'\s+'), '');

/// "녹차 (햇차)" → "녹차". 괄호 안은 별명이라 비교에서 뺍니다.
String productCore(String name) => _squash(name.replaceAll(RegExp(r'\(.*?\)'), ''));

/// 그 안주에 쓰인 특산품. 두 글자 미만의 이름은 우연히 겹치기 쉬워 연결하지 않습니다.
List<Product> matchProducts(String food, List<Product> products) {
  final text = _squash(food);
  final alias = foodAliases[food.trim()];
  return [
    for (final p in products)
      if (productCore(p.name).length >= 2 &&
          (text.contains(productCore(p.name)) || (alias != null && productCore(p.name) == _squash(alias))))
        p,
  ];
}

/// 그 달 제철인가. 열두 달 내내 나는 것은 "지금이 제철"이라 알릴 게 없어 false.
bool isInSeason(Product p, int month) => p.months.contains(month) && !months.every(p.months.contains);

/// 안주 하나와 이어진 특산품(없으면 빈 목록), 그 달 제철 여부.
class FoodLink {
  const FoodLink({required this.food, required this.products});
  final String food;
  final List<({Product product, bool inSeason})> products;
}

/// 술 하나의 안주마다 이어진 특산품과 제철 여부. 안주 순서는 그대로.
List<FoodLink> foodLinks(Drink drink, List<Product> products, int month) => [
  for (final food in drink.pairing)
    FoodLink(
      food: food,
      products: [for (final p in matchProducts(food, products)) (product: p, inSeason: isInSeason(p, month))],
    ),
];

/// 특산품 하나와 어울리는 술(안주 중 하나라도 그 특산품과 이어지면). 술의 원래 순서.
List<Drink> drinksForProduct(Product product, List<Drink> drinks) => [
  for (final d in drinks)
    if (d.pairing.any((food) => matchProducts(food, [product]).isNotEmpty)) d,
];

class BestPair {
  const BestPair({required this.product, required this.drink, required this.food});
  final Product product;
  final Drink drink;
  final String food;
}

/// 고른 달의 추천 조합: 그 달 제철인 특산품마다 어울리는 첫 술 하나. 술이 없는 특산품은 뺍니다. [limit] 개까지.
List<BestPair> bestPairs(List<Product> products, List<Drink> drinks, int month, {int limit = 4}) {
  final pairs = <BestPair>[];
  for (final product in products) {
    if (!isInSeason(product, month)) continue;
    for (final drink in drinks) {
      final food = drink.pairing.where((f) => matchProducts(f, [product]).isNotEmpty).firstOrNull;
      if (food != null) {
        pairs.add(BestPair(product: product, drink: drink, food: food));
        break; // 특산품마다 하나
      }
    }
    if (pairs.length >= limit) break;
  }
  return pairs;
}

/// 그 특산품이 제철인 달 중 보여 줄 달: 고른 달이 제철이면 그대로, 아니면 제철의 첫 달. 제철이 없으면 고른 달.
int monthToShow(Product product, int month) {
  if (product.months.contains(month) || product.months.isEmpty) return month;
  return product.months.reduce((a, b) => a < b ? a : b);
}
