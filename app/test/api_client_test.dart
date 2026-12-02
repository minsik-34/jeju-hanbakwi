import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';

import 'support.dart';

/// 가짜 서버: 받은 요청을 [seen] 에 적고, [reply] 가 정한 답을 UTF-8 로 돌려줍니다.
ApiClient clientWith(http.Response Function(http.Request) reply, List<Uri> seen) {
  return ApiClient(
    baseUrl: 'http://api.test',
    client: MockClient((request) async {
      seen.add(request.url);
      return reply(request);
    }),
  );
}

http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

void main() {
  test('getSpots 는 /spots?size=50 을 부르고 items 를 관광지로 바꾼다', () async {
    final seen = <Uri>[];
    final api = clientWith(
      (_) => jsonResponse({
        'items': [spotJson(), spotJson(id: 2, title: '천지연폭포')],
        'total': 2,
        'page': 1,
        'size': 50,
      }),
      seen,
    );
    final spots = await api.getSpots();
    expect(seen.single.path, '/spots');
    expect(seen.single.queryParameters, {'size': '50'});
    expect(spots.map((s) => s.title), ['성산일출봉', '천지연폭포']); // 한글이 깨지지 않음
  });

  test('getSpot: 있으면 관광지, 없는 번호(404)는 null', () async {
    final seen = <Uri>[];
    final api = clientWith(
      (r) => r.url.path == '/spots/1' ? jsonResponse(spotJson()) : jsonResponse({'detail': '관광지를 찾을 수 없습니다.'}, 404),
      seen,
    );
    expect((await api.getSpot(1))?.title, '성산일출봉');
    expect(await api.getSpot(999), isNull);
  });

  test('getSpot: 404 · 422 가 아닌 오류는 그대로 던진다', () async {
    final api = clientWith((_) => jsonResponse({'detail': 'DB 오류'}, 500), []);
    expect(api.getSpot(1), throwsA(isA<ApiException>().having((e) => e.message, 'message', 'DB 오류')));
  });

  test('getSeason 은 month 를 쿼리로 보내고 꽃 · 특산품을 받는다', () async {
    final seen = <Uri>[];
    final api = clientWith((_) => jsonResponse(seasonJson(month: 4)), seen);
    final season = await api.getSeason(4);
    expect(seen.single.toString(), 'http://api.test/local/season?month=4');
    expect(season.month, 4);
    expect(season.notice, notice);
    expect(season.flowers.single.name, '유채');
    expect(season.products.first.months, [10, 11, 12, 1]);
  });

  test('getDrinks · getBreweries 는 /local 주소를 부른다', () async {
    final seen = <Uri>[];
    final api = clientWith((r) => jsonResponse(r.url.path == '/local/drinks' ? drinksJson() : breweriesJson()), seen);
    final drinks = await api.getDrinks();
    final breweries = await api.getBreweries();
    expect(seen.map((u) => u.path), ['/local/drinks', '/local/breweries']);
    expect(drinks.items.first.pairing, ['돔베고기', '방어회']);
    expect(breweries.items.first.drinks, ['오메기술', '고소리술']);
    expect(breweries.items.first.lat, 33.433);
  });

  test('detail 이 글자가 아니면(입력 검사 오류) 웹과 같은 일반 안내', () async {
    final api = clientWith(
      (_) => jsonResponse({
        'detail': [
          {'msg': 'Input should be less than or equal to 12'},
        ],
      }, 422),
      [],
    );
    expect(
      api.getSeason(13),
      throwsA(
        isA<ApiException>()
            .having((e) => e.message, 'message', '서버 오류가 났어요. (422)')
            .having((e) => e.statusCode, 'status', 422),
      ),
    );
  });

  test('서버에 닿지 못하면 연결 안내 문구', () async {
    final api = ApiClient(baseUrl: 'http://api.test', client: MockClient((_) => throw Exception('끊김')));
    expect(
      api.getDrinks(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.message, 'message', contains('서버에 연결할 수 없어요'))
            .having((e) => e.statusCode, 'status', null),
      ),
    );
  });
}
