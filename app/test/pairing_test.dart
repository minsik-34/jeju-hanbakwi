// 술 · 안주 페어링 계산. 웹의 pairing.test.ts 와 같은 기대값입니다.
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/local.dart';
import 'package:jeju_hanbakwi/models/local.dart';

Product product(String id, String name, List<int> months) =>
    Product(id: id, name: name, kind: '', area: '', months: months, note: '');
Drink drink(String id, String name, List<String> pairing) =>
    Drink(id: id, name: name, kind: '', strength: '', story: '', taste: '', pairing: pairing);

void main() {
  final all = [for (var m = 1; m <= 12; m++) m];
  final products = [
    product('okdom', '옥돔', [12, 1, 2, 3]),
    product('blackpork', '흑돼지', all),
    product('buckwheat', '메밀', [9, 10, 11]),
    product('tea', '녹차 (햇차)', [4, 5]),
    product('garlic', '대정 마늘', [5, 6]),
    product('mom', '모자반 (몸)', [3, 4]),
    product('mu', '무', [11]),
  ];
  final drinks = [
    drink('omegi', '오메기술', ['옥돔구이', '빙떡']),
    drink('gosori', '고소리술', ['흑돼지 구이', '돔베고기']),
    drink('wine', '감귤 와인', ['회', '샐러드']),
    drink('makgeolli', '제주 막걸리', ['해물파전', '몸국']),
  ];
  List<String> ids(List<Product> l) => [for (final p in l) p.id];

  test('productCore: 괄호 안 별명과 공백을 뺀다', () {
    expect(productCore('녹차 (햇차)'), '녹차');
    expect(productCore('대정 마늘'), '대정마늘');
  });

  test('matchProducts: 이름 포함 · 별칭 · 한 글자/일반어는 잇지 않는다', () {
    expect(ids(matchProducts('옥돔구이', products)), ['okdom']);
    expect(ids(matchProducts('흑돼지 구이', products)), ['blackpork']);
    expect(ids(matchProducts('빙떡', products)), ['buckwheat']);
    expect(ids(matchProducts('몸국', products)), ['mom']);
    expect(ids(matchProducts('돔베고기', products)), ['blackpork']);
    expect(matchProducts('회', products), isEmpty);
    expect(matchProducts('무침', products), isEmpty);
  });

  test('isInSeason: 그 달 제철만, 연중은 아님', () {
    expect(isInSeason(products[0], 12), isTrue);
    expect(isInSeason(products[0], 6), isFalse);
    expect(isInSeason(products[1], 12), isFalse);
  });

  test('foodLinks: 안주 순서와 제철 여부, 이어지는 게 없으면 빈 목록', () {
    final links = foodLinks(drinks[0], products, 12);
    expect([for (final l in links) l.food], ['옥돔구이', '빙떡']);
    expect([for (final x in links[0].products) (x.product.id, x.inSeason)], [('okdom', true)]);
    expect([for (final x in links[1].products) (x.product.id, x.inSeason)], [('buckwheat', false)]);
    expect(foodLinks(drinks[2], products, 12).every((l) => l.products.isEmpty), isTrue);
  });

  test('drinksForProduct', () {
    expect([for (final d in drinksForProduct(products[0], drinks)) d.id], ['omegi']);
    expect([for (final d in drinksForProduct(products[1], drinks)) d.id], ['gosori']);
    expect(drinksForProduct(products[4], drinks), isEmpty);
  });

  test('bestPairs: 제철 특산품마다 술 하나, 연중 제외, limit', () {
    expect([for (final p in bestPairs(products, drinks, 12)) (p.product.id, p.drink.id, p.food)], [('okdom', 'omegi', '옥돔구이')]);
    expect([for (final p in bestPairs(products, drinks, 3)) p.product.id], ['okdom', 'mom']);
    expect(bestPairs(products, drinks, 7), isEmpty);
    expect(bestPairs(products, drinks, 3, limit: 1), hasLength(1));
  });

  test('monthToShow', () {
    expect(monthToShow(products[0], 1), 1);
    expect(monthToShow(products[0], 7), 1);
    expect(monthToShow(products[2], 1), 9);
    expect(monthToShow(product('x', 'x', []), 5), 5);
  });
}
