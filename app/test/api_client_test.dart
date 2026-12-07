import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/models/chat.dart';

import 'support.dart';

/// 가짜 서버: 받은 요청을 [seen] 에 적고, [reply] 가 정한 답을 UTF-8 로 돌려줍니다.
ApiClient clientWith(
  http.Response Function(http.Request) reply,
  List<Uri> seen,
) {
  return ApiClient(
    baseUrl: 'http://api.test',
    client: MockClient((request) async {
      seen.add(request.url);
      return reply(request);
    }),
  );
}

http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );

void main() {
  test('getSpotPage 는 조건 · 커서 · limit 을 보내고 next_cursor 를 읽는다', () async {
    final seen = <Uri>[];
    final api = clientWith(
      (_) => jsonResponse({
        'items': [spotJson(), spotJson(id: 2, title: '천지연폭포')],
        'total': 69,
        'next_cursor': 'abc',
      }),
      seen,
    );
    final page = await api.getSpotPage(q: '폭포', cursor: 'c1', limit: 2);
    expect(seen.single.path, '/spots');
    expect(seen.single.queryParameters, {'q': '폭포', 'cursor': 'c1', 'limit': '2'}); // 빈 theme 는 보내지 않음
    expect(page.items.map((s) => s.title), ['성산일출봉', '천지연폭포']); // 한글이 깨지지 않음
    expect(page.total, 69);
    expect(page.nextCursor, 'abc');
  });

  test('getAllSpots 는 커서를 끝까지 따라가 겹침 · 빠짐 없이 이어 붙인다', () async {
    final seen = <Uri>[];
    final all = List.generate(69, (index) => spotJson(id: index + 1, title: '장소 ${index + 1}'));
    final api = clientWith((request) {
      final cursor = request.url.queryParameters['cursor'];
      final start = cursor == null ? 0 : int.parse(cursor);
      final limit = int.parse(request.url.queryParameters['limit']!);
      final items = all.skip(start).take(limit).toList();
      final end = start + items.length;
      return jsonResponse({'items': items, 'total': all.length, 'next_cursor': end < all.length ? '$end' : null});
    }, seen);

    final result = await api.getAllSpots(theme: '바다');

    expect(result.items, hasLength(69));
    expect(result.items.map((s) => s.id).toSet(), hasLength(69));
    expect(result.items.last.title, '장소 69');
    expect(result.nextCursor, isNull);
    expect(seen.map((uri) => uri.queryParameters['cursor']), [null, '50']);
    expect(seen.every((uri) => uri.queryParameters['theme'] == '바다' && uri.queryParameters['limit'] == '50'), isTrue);
  });

  test('createPlan 은 요청을 보내고 일정 응답을 읽는다', () async {
    final seen = <Uri>[];
    final api = clientWith((request) {
      expect(request.method, 'POST');
      expect(request.headers['content-type'], 'application/json');
      expect(jsonDecode(request.body), {
        'message': '부모님과 바다 여행',
        'days': 2,
        'companions': '부모님',
        'start_date': '2026-12-03',
      });
      return jsonResponse(planJson());
    }, seen);

    final plan = await api.createPlan(
      message: '부모님과 바다 여행',
      days: 2,
      companions: '부모님',
      startDate: DateTime(2026, 12, 3),
    );

    expect(seen.single.path, '/agent/plan');
    expect(plan.mode, 'rule');
    expect(plan.itinerary.single.items.single.title, '성산일출봉');
    // 예전 응답(kind 없음)은 관광지로 읽습니다.
    expect(plan.itinerary.single.items.single.isBrewery, isFalse);
  });

  test('createPlan 은 술 · 특산품 선택(include)을 보내고 양조장 줄을 읽는다', () async {
    final api = clientWith((request) {
      expect(jsonDecode(request.body)['include'], ['brewery', 'season']);
      return jsonResponse({
        ...planJson(),
        'itinerary': [
          {
            'day': 1,
            'date': null,
            'weather': null,
            'items': [
              {
                'time': '오후',
                'kind': 'brewery',
                'spot_id': null,
                'brewery_id': 'jeju-saemju',
                'title': '제주샘주',
                'reason': '오메기술을 빚는 곳이에요.',
              },
            ],
          },
        ],
      });
    }, []);

    final plan = await api.createPlan(
      message: '바다',
      days: 1,
      include: ['brewery', 'season'],
    );

    final brewery = plan.itinerary.single.items.last;
    expect(brewery.isBrewery, isTrue);
    expect(brewery.spotId, isNull);
    expect(brewery.breweryId, 'jeju-saemju');
  });

  test('sendChatMessage 는 대화 기록을 상담 주소로 보내고 답변을 읽는다', () async {
    final seen = <Uri>[];
    final api = clientWith((request) {
      expect(request.method, 'POST');
      expect(request.headers['authorization'], 'Bearer test-user-token');
      expect(jsonDecode(request.body), {
        'messages': [
          {'role': 'user', 'content': '오메기술은 어떤 술이야?'},
        ],
      });
      expect(request.headers['x-gemini-api-key'], 'personal-key');
      return jsonResponse({
        'answer': '맑은 술(약주)이며 은은한 단맛이 있어요.',
        'free_remaining': 0,
        'used_personal_key': true,
      });
    }, seen);

    final answer = await api.sendChatMessage(
      messages: [const ChatTurn(role: 'user', content: '오메기술은 어떤 술이야?')],
      accessToken: 'test-user-token',
      personalApiKey: 'personal-key',
    );

    expect(seen.single.path, '/agent/chat');
    expect(answer.answer, '맑은 술(약주)이며 은은한 단맛이 있어요.');
    expect(answer.freeRemaining, 0);
    expect(answer.usedPersonalKey, isTrue);
  });

  test('동의: 조회 · 동의(버전과 필수 두 항목) · 철회(204) 모두 로그인 토큰을 보낸다', () async {
    final seen = <Uri>[];
    final api = clientWith((request) {
      expect(request.headers['authorization'], 'Bearer t1');
      expect(request.url.path, '/me/consent');
      switch (request.method) {
        case 'GET':
          return jsonResponse({
            'version': '2026-12-04',
            'agreed': false,
            'agreed_at': null,
          });
        case 'POST':
          expect(jsonDecode(request.body), {
            'version': '2026-12-04',
            'agree_privacy': true,
            'over_14': true,
          });
          return jsonResponse({
            'version': '2026-12-04',
            'agreed': true,
            'agreed_at': '2026-12-04T01:00:00Z',
          });
        default:
          return http.Response('', 204);
      }
    }, seen);

    expect((await api.getConsent('t1')).agreed, isFalse);
    expect((await api.agreeConsent('t1', '2026-12-04')).agreed, isTrue);
    await api.withdrawConsent('t1');
    expect(seen, hasLength(3));
  });

  test('동의서가 바뀌었으면(409) 서버 설명과 상태 코드를 오류로 낸다', () async {
    final api = clientWith(
      (_) => jsonResponse({'detail': '동의서가 바뀌었어요.'}, 409),
      <Uri>[],
    );
    await expectLater(
      api.agreeConsent('t1', 'old'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 409)
            .having((e) => e.message, 'message', '동의서가 바뀌었어요.'),
      ),
    );
  });

  test('getGift 는 고른 값을 쿼리로 보내고 선물 조합을 읽는다', () async {
    final seen = <Uri>[];
    final api = clientWith((_) => jsonResponse(giftJson(drink: true)), seen);
    final gift = await api.getGift(budget: 'big', recipient: '부모님', drink: true, month: 12);
    expect(seen.single.path, '/local/gift');
    expect(seen.single.queryParameters, {'budget': 'big', 'recipient': '부모님', 'drink': 'true', 'month': '12'});
    expect(gift.items.map((i) => i.name), ['오메기술', '한라봉']);
    expect(gift.note, contains('가격은 자료에 없어'));
  });

  test('상담 기록: 목록 · 열기 · 저장 · 지우기 주소와 본문', () async {
    final seen = <http.Request>[];
    final log = {'id': 7, 'title': '오메기술은?', 'created_at': '2026-12-04T04:40:17Z'};
    final api = clientWith((request) {
      seen.add(request);
      if (request.method == 'DELETE') return http.Response('', 204);
      if (request.method == 'POST') return jsonResponse(log, 201);
      if (request.url.path == '/me/chats') return jsonResponse([log]);
      return jsonResponse({
        ...log,
        'messages': [
          {'role': 'user', 'content': '오메기술은?'},
          {'role': 'assistant', 'content': '좁쌀 술이에요.'},
        ],
      });
    }, []);

    final list = await api.getChatLogs('tok');
    final opened = await api.getChatLog('tok', 7);
    final saved = await api.saveChatLog('tok', const [ChatTurn(role: 'user', content: '오메기술은?')]);
    await api.deleteChatLog('tok', 7);

    expect(list.single.title, '오메기술은?');
    expect(opened.messages.last.role, 'assistant');
    expect(saved.id, 7);
    expect(seen.map((r) => '${r.method} ${r.url.path}'), [
      'GET /me/chats',
      'GET /me/chats/7',
      'POST /me/chats',
      'DELETE /me/chats/7',
    ]);
    expect(jsonDecode(seen[2].body), {
      'messages': [
        {'role': 'user', 'content': '오메기술은?'},
      ],
    });
    expect(seen.every((r) => r.headers['Authorization'] == 'Bearer tok'), isTrue);
  });

  test('술 · 특산품 찜: 목록 · 넣기 · 빼기 주소와 로그인 토큰', () async {
    final seen = <http.Request>[];
    final api = clientWith((request) {
      seen.add(request);
      if (request.method == 'GET') {
        return jsonResponse({
          'items': [
            {'type': 'drink', 'id': 'omegi', 'name': '오메기술', 'kind': '맑은 술(약주)'},
          ],
        });
      }
      if (request.method == 'POST') return jsonResponse({'type': 'product', 'id': 'tangerine'}, 201);
      return http.Response('', 204);
    }, []);

    final list = await api.getLocalFavorites('tok');
    await api.addLocalFavorite('tok', 'product', 'tangerine');
    await api.removeLocalFavorite('tok', 'product', 'tangerine');

    expect(list.single.name, '오메기술');
    expect(seen.map((r) => '${r.method} ${r.url.path}'), [
      'GET /me/local-favorites',
      'POST /me/local-favorites',
      'DELETE /me/local-favorites/product/tangerine',
    ]);
    expect(seen.every((r) => r.headers['Authorization'] == 'Bearer tok'), isTrue);
    expect(jsonDecode(seen[1].body), {'type': 'product', 'id': 'tangerine'});
  });

  test('찜 빼기가 실패하면 서버 안내로 오류를 낸다', () async {
    final api = clientWith((_) => jsonResponse({'detail': '로그인이 필요해요.'}, 401), []);
    expect(
      () => api.removeLocalFavorite('tok', 'drink', 'omegi'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
    );
  });

  test('getSpot: 있으면 관광지, 없는 번호(404)는 null', () async {
    final seen = <Uri>[];
    final api = clientWith(
      (r) => r.url.path == '/spots/1'
          ? jsonResponse(spotJson())
          : jsonResponse({'detail': '관광지를 찾을 수 없습니다.'}, 404),
      seen,
    );
    expect((await api.getSpot(1))?.title, '성산일출봉');
    expect(await api.getSpot(999), isNull);
  });

  test('getSpot: 404 · 422 가 아닌 오류는 그대로 던진다', () async {
    final api = clientWith((_) => jsonResponse({'detail': 'DB 오류'}, 500), []);
    expect(
      api.getSpot(1),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'DB 오류')),
    );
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
    final api = clientWith(
      (r) => jsonResponse(
        r.url.path == '/local/drinks' ? drinksJson() : breweriesJson(),
      ),
      seen,
    );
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
    final api = ApiClient(
      baseUrl: 'http://api.test',
      client: MockClient((_) => throw Exception('끊김')),
    );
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
