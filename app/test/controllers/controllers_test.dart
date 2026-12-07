// 컨트롤러는 위젯 없이 시험합니다. (화면 없이 상태가 맞게 바뀌는지)
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/controllers/explore_controller.dart';
import 'package:jeju_hanbakwi/controllers/loader.dart';
import 'package:jeju_hanbakwi/controllers/local_controller.dart';
import 'package:jeju_hanbakwi/controllers/local_favorites_controller.dart';
import 'package:jeju_hanbakwi/controllers/chat_logs_controller.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/models/chat.dart';
import 'package:jeju_hanbakwi/models/local.dart';
import 'package:jeju_hanbakwi/models/spot.dart';

import '../support.dart';

void main() {
  group('Loader', () {
    test('불러오면 data, 실패하면 error 와 data 비움, 다시 부르면 복구', () async {
      final api = FakeApi();
      final loader = Loader(api.getDrinks);
      expect(loader.loading, isTrue);
      await loader.load();
      expect(loader.data?.items, hasLength(2));

      api.failDrinks = true;
      await loader.load();
      expect(loader.error, contains('서버에 연결할 수 없어요'));
      expect(loader.data, isNull);
      expect(loader.loading, isFalse);

      api.failDrinks = false;
      await loader.load();
      expect(loader.error, isNull);
      expect(loader.data?.items, hasLength(2));
    });

    test('dispose 뒤에 도착한 응답은 무시한다(오류 없음)', () async {
      final loader = Loader(FakeApi().getDrinks);
      final pending = loader.load();
      loader.dispose();
      await pending;
      expect(loader.isDisposed, isTrue);
    });
  });

  group('ExploreController', () {
    List<Spot> many(int n) => List.generate(n, (i) => Spot.fromJson(spotJson(id: i + 1, title: '장소 ${i + 1}')));

    test('처음 한 번 받고, 검색어 · 테마를 바꾸면 서버에 그 조건으로 다시 묻는다', () async {
      final api = FakeApi();
      final c = ExploreController(api: api);
      await c.load();
      expect(c.visible, hasLength(3));
      expect(c.total, 3);
      expect(api.spotsCalls, 1);

      await c.search('  폭포 ');
      expect(c.query, '폭포');
      expect(c.visible.map((s) => s.title), ['천지연폭포']);
      expect(c.total, 1);

      await c.search('');
      await c.toggleTheme('바다');
      expect(c.visible, hasLength(2));
      await c.toggleTheme('바다'); // 같은 테마를 다시 누르면 풀림
      expect(c.theme, '');
      expect(c.visible, hasLength(3));
      expect(api.spotsCalls, 5); // 조건이 바뀔 때마다 서버가 거름
    });

    test('apply 는 검색어와 테마를 한꺼번에 바꾼다', () async {
      final c = ExploreController(api: FakeApi());
      await c.load();
      await c.apply(q: '일출', theme: '바다');
      expect(c.visible.map((s) => s.title), ['성산일출봉']);
      await c.apply(theme: '폭포');
      expect(c.query, '');
      expect(c.visible.map((s) => s.title), ['천지연폭포']);
    });

    test('첫 쪽만 받고 loadMore 로 커서를 따라 이어 붙인다(겹침 없음)', () async {
      final api = FakeApi(spots: many(45));
      final c = ExploreController(api: api);
      await c.load();
      expect(c.visible, hasLength(20));
      expect(c.total, 45);
      expect(c.hasMore, isTrue);

      await c.loadMore();
      expect(c.visible, hasLength(40));
      await c.loadMore();
      expect(c.visible, hasLength(45));
      expect(c.hasMore, isFalse);
      expect(c.visible.map((s) => s.id).toSet(), hasLength(45));

      final calls = api.spotsCalls;
      await c.loadMore(); // 끝이면 서버를 부르지 않음
      expect(api.spotsCalls, calls);
    });

    test('더 보기를 빠르게 두 번 눌러도 같은 묶음이 두 번 붙지 않는다', () async {
      final api = FakeApi(spots: many(45));
      final c = ExploreController(api: api);
      await c.load();
      final calls = api.spotsCalls;

      final first = c.loadMore();
      final second = c.loadMore(); // 받는 중이라 무시됨
      await Future.wait([first, second]);

      expect(api.spotsCalls, calls + 1);
      expect(c.visible, hasLength(40));
      expect(c.visible.map((s) => s.id).toSet(), hasLength(40));
    });

    test('조건을 바꾸면 처음부터 다시 받고, 지도 모드는 모두 받는다', () async {
      final c = ExploreController(api: FakeApi(spots: many(45)));
      await c.load();
      await c.loadMore();
      expect(c.visible, hasLength(40));

      await c.search('장소 4'); // 4, 40~45 → 7곳
      expect(c.visible, hasLength(7));
      expect(c.hasMore, isFalse);

      await c.search('');
      expect(c.visible, hasLength(20)); // 다시 첫 쪽부터
      await c.setMapMode(true);
      expect(c.visible, hasLength(45));
      expect(c.hasMore, isFalse);
      await c.setMapMode(false);
      expect(c.visible, hasLength(20));
    });

    test('더 보기가 실패하면 받은 목록은 그대로 두고 안내 글만 남기며, 다시 누르면 이어진다', () async {
      final api = FakeApi(spots: many(45));
      final c = ExploreController(api: api);
      await c.load();
      api.failSpots = true;
      await c.loadMore();
      expect(c.moreError, isNotNull);
      expect(c.visible, hasLength(20));
      expect(c.loadingMore, isFalse);
      expect(c.hasMore, isTrue);

      api.failSpots = false;
      await c.loadMore();
      expect(c.moreError, isNull);
      expect(c.visible, hasLength(40));
    });

    test('처음 불러오기가 실패하면 오류 글을 두고 목록을 비운다', () async {
      final api = FakeApi()..failSpots = true;
      final c = ExploreController(api: api);
      await c.load();
      expect(c.error, isNotNull);
      expect(c.visible, isEmpty);
    });
  });

  group('LocalController', () {
    test('처음 달은 넘겨준 달, 세 부분을 함께 불러오고 안내 글을 꺼낸다', () async {
      final api = FakeApi();
      final c = LocalController(api: api, month: 11);
      await c.start();
      expect(api.seasonMonths, [11]);
      expect(c.season.data?.products, hasLength(2));
      expect(c.drinks.data?.items, hasLength(2));
      expect(c.visibleBreweries, hasLength(2));
      expect(c.notice, notice);
    });

    test('달을 바꾸면 그 달로 제철만 다시 부른다', () async {
      final api = FakeApi();
      final c = LocalController(api: api, month: 11);
      await c.start();
      await c.setMonth(4);
      expect(api.seasonMonths, [11, 4]);
      expect(c.month, 4);
      expect(c.season.data?.flowers.single.name, '유채');
    });

    test('선물: 처음은 친구 · 3~7만 원 · 술 없이, 고른 값과 달로 다시 부른다', () async {
      final api = FakeApi();
      final c = LocalController(api: api, month: 12);
      await c.start();
      expect(api.lastGift, {'budget': 'mid', 'recipient': '친구', 'drink': false, 'month': 12});
      expect(c.gift.data?.items.single.name, '한라봉');

      await c.setGift(recipient: '부모님', drink: true);
      expect(api.lastGift, {'budget': 'mid', 'recipient': '부모님', 'drink': true, 'month': 12});
      expect(c.gift.data?.items.first.isDrink, isTrue);

      await c.setMonth(4);
      expect(api.lastGift['month'], 4);
    });

    test('선물을 못 불러와도 나머지 부분은 그대로', () async {
      final api = FakeApi()..failGift = true;
      final c = LocalController(api: api, month: 12);
      await c.start();
      expect(c.gift.error, isNotNull);
      expect(c.drinks.data?.items, hasLength(2));
    });

    test('술을 고르면 그 술을 빚는 양조장만, 빈 글자면 전부', () async {
      final c = LocalController(api: FakeApi(), month: 11);
      await c.start();
      c.setDrink('감귤 와인');
      expect(c.visibleBreweries.map((b) => b.name), ['시트러스']);
      c.setDrink('');
      expect(c.visibleBreweries, hasLength(2));
    });

    test('한 부분이 실패해도 나머지는 보인다', () async {
      final api = FakeApi()..failSeason = true;
      final c = LocalController(api: api, month: 11);
      await c.start();
      expect(c.season.error, isNotNull);
      expect(c.drinks.data, isNotNull);
      expect(c.notice, notice); // 안내는 전통주 응답에서 꺼냄
    });

    test('달을 빠르게 바꾸면 늦게 온 옛 응답이 새 달을 덮지 않는다', () async {
      final api = GatedSeasonApi();
      final c = LocalController(api: api, month: 11);
      final first = c.setMonth(4); // 4월 요청
      final second = c.setMonth(7); // 바로 7월 요청
      final july = api.pending.firstWhere((p) => p.month == 7);
      final april = api.pending.firstWhere((p) => p.month == 4);
      july.done.complete(Season.fromJson(seasonJson(month: 7)));
      await second;
      april.done.complete(Season.fromJson(seasonJson(month: 4))); // 늦게 도착
      await first;
      expect(c.season.data?.month, 7);
      expect(c.season.loading, isFalse);
      // 처음 만들 때 요청은 없으므로(start 전) 남은 것이 없어야 함
      expect(api.pending.where((p) => !p.done.isCompleted), isEmpty);
    });
  });

  group('LocalFavoritesController', () {
    test('로그인 전에는 서버를 부르지 않고, 누르기도 무시한다', () async {
      final api = FakeApi();
      final c = LocalFavoritesController(api: api);
      await c.loadFor(null);
      await c.toggle('drink', 'omegi');
      expect(api.lastFavoriteToken, isNull);
      expect(c.keys, isEmpty);
      expect(api.favorites, isEmpty);
    });

    test('로그인하면 그 사람 찜을 불러오고, 누르면 넣고 다시 누르면 뺀다', () async {
      final api = FakeApi()..favorites.add('product:tangerine');
      final c = LocalFavoritesController(api: api);
      await c.loadFor('token-a');
      expect(api.lastFavoriteToken, 'token-a');
      expect(c.isFavorite('product', 'tangerine'), isTrue);

      await c.toggle('drink', 'omegi');
      expect(c.isFavorite('drink', 'omegi'), isTrue);
      expect(api.favorites, contains('drink:omegi'));

      await c.toggle('drink', 'omegi');
      expect(c.isFavorite('drink', 'omegi'), isFalse);
      expect(api.favorites, isNot(contains('drink:omegi')));
    });

    test('서버가 실패하면 누르기 전으로 되돌리고 안내를 남긴다', () async {
      final api = FakeApi();
      final c = LocalFavoritesController(api: api);
      await c.loadFor('token-a');
      api.failFavorites = true;
      await c.toggle('drink', 'omegi');
      expect(c.isFavorite('drink', 'omegi'), isFalse);
      expect(c.error, isNotNull);
    });

    test('로그아웃하면 이전 사람의 찜을 지운다', () async {
      final api = FakeApi()..favorites.add('drink:omegi');
      final c = LocalFavoritesController(api: api);
      await c.loadFor('token-a');
      expect(c.keys, isNotEmpty);
      await c.loadFor(null);
      expect(c.keys, isEmpty);
      expect(c.signedIn, isFalse);
    });
  });

  group('ChatLogsController', () {
    const turns = [
      ChatTurn(role: 'user', content: '오메기술은 어떤 술이야?'),
      ChatTurn(role: 'assistant', content: '좁쌀로 빚은 술이에요.'),
    ];

    test('토큰이 없으면 부르지 않고, 저장 → 목록 → 열기 → 지우기', () async {
      final api = FakeApi();
      final c = ChatLogsController(api: api);
      await c.loadFor(null);
      await c.save(turns);
      expect(api.chatLogs, isEmpty);

      await c.loadFor('tok');
      expect(c.logs, isEmpty);
      await c.save(turns);
      expect(c.notice, '대화를 저장했어요.');
      expect(c.logs.single.title, '오메기술은 어떤 술이야?');

      await c.open(c.logs.single.id);
      expect(c.opened?.messages, hasLength(2));

      await c.remove(c.logs.single.id);
      expect(c.logs, isEmpty);
      expect(c.opened, isNull);
      expect(c.notice, '기록을 지웠어요.');
    });

    test('저장이 403(동의 필요)이면 안내를 남기고 동의 상태를 다시 묻게 한다', () async {
      var asked = 0;
      final api = FakeApi()..saveChatError = const ApiException('먼저 동의해 주세요.', statusCode: 403);
      final c = ChatLogsController(api: api, onConsentRequired: () => asked++);
      await c.loadFor('tok');
      await c.save(turns);
      expect(c.error, '먼저 동의해 주세요.');
      expect(asked, 1);
      expect(c.busy, isFalse);
    });

    test('목록을 못 불러오면 listError, 토큰이 없어지면(로그아웃 · 철회) 모두 비운다', () async {
      final api = FakeApi()..failChatLogs = true;
      final c = ChatLogsController(api: api);
      await c.loadFor('tok');
      expect(c.listError, isNotNull);

      api.failChatLogs = false;
      await c.reload();
      expect(c.listError, isNull);
      await c.save(turns);
      await c.loadFor(null);
      expect(c.logs, isEmpty);
    });
  });
}
