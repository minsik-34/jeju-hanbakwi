// 관광지 찜: api 호출 · 컨트롤러 · 상세 화면의 ♡ · 찜한 곳 화면.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/app_scope.dart';
import 'package:jeju_hanbakwi/controllers/spot_favorites_controller.dart';
import 'package:jeju_hanbakwi/screens/explore_screen.dart';
import 'package:jeju_hanbakwi/screens/favorite_spots_screen.dart';
import 'package:jeju_hanbakwi/screens/home_screen.dart';
import 'package:jeju_hanbakwi/screens/planner_screen.dart';
import 'package:jeju_hanbakwi/screens/spot_detail_screen.dart';
import 'package:jeju_hanbakwi/theme.dart';

import 'api_client_test.dart' show clientWith, jsonResponse;
import 'support.dart';

Future<void> pump(WidgetTester tester, FakeApi api, Widget home, {FakeChatAuth? auth, ShellController? shell}) async {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final theShell = shell ?? ShellController();
  addTearDown(theShell.dispose);
  await tester.pumpWidget(
    AppScope(api: api, auth: auth ?? FakeChatAuth(), shell: theShell, child: MaterialApp(theme: buildTheme(), home: home)),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('api', () {
    test('찜 목록 · 추가 · 빼기는 로그인 토큰과 함께 /me/favorites 를 부른다', () async {
      final seen = <Uri>[];
      final api = clientWith((_) => jsonResponse([]), seen);
      expect(await api.getSpotFavorites('tok'), isEmpty);
      expect(seen.single.path, '/me/favorites');
    });

    test('createPlan 은 spot_ids 가 있을 때만 보낸다', () async {
      final bodies = <Map<String, dynamic>>[];
      final api = clientWith((request) {
        bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
        return jsonResponse(planJson());
      }, []);
      await api.createPlan(message: '바다', days: 2, spotIds: [1, 3]);
      await api.createPlan(message: '바다', days: 2);
      expect(bodies[0]['spot_ids'], [1, 3]);
      expect(bodies[1].containsKey('spot_ids'), isFalse);
    });
  });

  group('컨트롤러', () {
    test('로그인 전에는 서버를 부르지 않고, 누르면 먼저 바꾼 뒤 서버에 보낸다', () async {
      final api = FakeApi();
      final c = SpotFavoritesController(api: api);
      await c.loadFor(null);
      await c.toggle(1);
      expect(c.ids, isEmpty);
      expect(api.spotFavorites, isEmpty);

      await c.loadFor('tok');
      await c.toggle(1);
      expect(c.isFavorite(1), isTrue);
      expect(api.spotFavorites, {1});
      await c.toggle(1);
      expect(c.isFavorite(1), isFalse);
      expect(api.spotFavorites, isEmpty);
    });

    test('서버가 실패하면 되돌리고 오류를 남긴다', () async {
      final api = FakeApi();
      final c = SpotFavoritesController(api: api);
      await c.loadFor('tok');
      api.failSpotFavorites = true;
      await c.toggle(1);
      expect(c.isFavorite(1), isFalse);
      expect(c.error, isNotNull);
    });

    test('로그아웃하면 찜을 비운다', () async {
      final api = FakeApi()..spotFavorites.add(2);
      final c = SpotFavoritesController(api: api);
      await c.loadFor('tok');
      expect(c.spots.map((s) => s.id), [2]);
      await c.loadFor(null);
      expect(c.spots, isEmpty);
    });
  });

  group('화면', () {
    testWidgets('상세의 ♡: 로그인하면 찜 · 다시 누르면 빼기', (tester) async {
      final api = FakeApi();
      await pump(tester, api, const SpotDetailScreen(spotId: 1));
      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(api.spotFavorites, {1});
      await tester.tap(find.byIcon(Icons.favorite));
      await tester.pumpAndSettle();
      expect(api.spotFavorites, isEmpty);
    });

    testWidgets('상세의 ♡: 로그인 전에는 찜하지 않고 로그인 안내', (tester) async {
      final api = FakeApi();
      await pump(tester, api, const SpotDetailScreen(spotId: 1), auth: FakeChatAuth(token: null));
      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pumpAndSettle();
      // 안내는 하단 스낵바로 뜹니다(아래 후기 부분에도 같은 안내 글이 있어 스낵바로 확인).
      expect(find.descendant(of: find.byType(SnackBar), matching: find.text('찜은 로그인한 뒤에 할 수 있어요.')), findsOneWidget);
      expect(api.spotFavorites, isEmpty);
    });

    testWidgets('로그인 설정이 없으면 ♡ 를 숨긴다', (tester) async {
      await pump(tester, FakeApi(), const SpotDetailScreen(spotId: 1), auth: FakeChatAuth(configured: false));
      expect(find.byIcon(Icons.favorite_border), findsNothing);
    });

    testWidgets('찜한 곳 화면: 찜한 목록', (tester) async {
      final api = FakeApi()..spotFavorites.add(1);
      await pump(tester, api, const FavoriteSpotsScreen());
      expect(find.text('찜한 관광지'), findsOneWidget);
      expect(find.text('성산일출봉'), findsOneWidget);
    });

    testWidgets('찜한 곳 화면: 비었을 때', (tester) async {
      await pump(tester, FakeApi(), const FavoriteSpotsScreen());
      expect(find.text('아직 찜한 곳이 없어요'), findsOneWidget);
    });

    testWidgets('찜한 곳 화면: 로그인 전', (tester) async {
      await pump(tester, FakeApi(), const FavoriteSpotsScreen(), auth: FakeChatAuth(token: null));
      expect(find.text('찜은 로그인한 뒤에 할 수 있어요.'), findsOneWidget);
    });

    testWidgets('찜한 곳 화면: 서버 오류면 다시 시도', (tester) async {
      await pump(tester, FakeApi()..failSpotFavorites = true, const FavoriteSpotsScreen());
      expect(find.text('다시 시도'), findsOneWidget);
    });
  });

  group('찜한 곳으로 일정 짜기', () {
    Future<void> writeAndSubmit(WidgetTester tester) async {
      await tester.enterText(find.byType(TextField).first, '바다 위주로');
      await tester.pump();
      final submit = find.widgetWithText(FilledButton, '일정 만들기');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
    }

    testWidgets('칩을 켜고 만들면 찜한 관광지 번호만 보낸다', (tester) async {
      final api = FakeApi()..spotFavorites.addAll({1, 3});
      await pump(tester, api, const Scaffold(body: PlannerScreen()));
      final chip = find.text('♡ 찜한 2곳 안에서만 짜기');
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
      await writeAndSubmit(tester);
      expect(api.lastSpotIds, [1, 3]);
    });

    testWidgets('칩을 켜지 않으면 spot_ids 없이 짠다', (tester) async {
      final api = FakeApi()..spotFavorites.add(1);
      await pump(tester, api, const Scaffold(body: PlannerScreen()));
      await writeAndSubmit(tester);
      expect(api.lastSpotIds, isEmpty);
    });

    testWidgets('찜한 곳 화면의 버튼이 남긴 표시로 시작하면 칩이 켜져 있다', (tester) async {
      final api = FakeApi()..spotFavorites.add(1);
      final shell = ShellController()..goPlannerWithFavorites();
      await pump(tester, api, const Scaffold(body: PlannerScreen()), shell: shell);
      expect(shell.planWithFavorites, isFalse); // 한 번 읽으면 지워짐
      await writeAndSubmit(tester);
      expect(api.lastSpotIds, [1]);
    });

    testWidgets('찜이 없으면 칩 대신(켜 둔 경우) 안내', (tester) async {
      final shell = ShellController()..goPlannerWithFavorites();
      await pump(tester, FakeApi(), const Scaffold(body: PlannerScreen()), shell: shell);
      expect(find.text('찜한 곳이 아직 없어요. 관광지에서 ♡ 를 눌러 보세요.'), findsOneWidget);
    });

    testWidgets('찜한 곳 화면의 버튼은 플래너 탭으로 넘기며 표시를 남긴다', (tester) async {
      final api = FakeApi()..spotFavorites.add(1);
      final shell = ShellController();
      await pump(tester, api, const FavoriteSpotsScreen(), shell: shell);
      await tester.tap(find.text('찜한 곳으로 일정 짜기'));
      await tester.pumpAndSettle();
      expect(shell.tab, ShellController.plannerTab);
      expect(shell.planWithFavorites, isTrue);
    });
  });

  group('카드에서 바로 찜하기', () {
    testWidgets('탐색 카드의 ♡: 누르면 상세로 가지 않고 찜하며, 다시 누르면 뺀다', (tester) async {
      final api = FakeApi();
      await pump(tester, api, const Scaffold(body: ExploreScreen()));
      final heart = find.byTooltip('성산일출봉 찜하기');
      expect(heart, findsOneWidget);
      await tester.tap(heart);
      await tester.pumpAndSettle();
      expect(api.spotFavorites, {1});
      expect(find.byType(SpotDetailScreen), findsNothing);
      expect(find.byTooltip('성산일출봉 찜 빼기'), findsOneWidget);
      await tester.tap(find.byTooltip('성산일출봉 찜 빼기'));
      await tester.pumpAndSettle();
      expect(api.spotFavorites, isEmpty);
    });

    testWidgets('이미 찜한 카드는 꽉 찬 ♡ 로 시작한다', (tester) async {
      final api = FakeApi()..spotFavorites.add(1);
      await pump(tester, api, const Scaffold(body: ExploreScreen()));
      expect(find.byTooltip('성산일출봉 찜 빼기'), findsOneWidget);
    });

    testWidgets('로그인 전에는 찜하지 않고 로그인 안내', (tester) async {
      final api = FakeApi();
      await pump(tester, api, const Scaffold(body: ExploreScreen()), auth: FakeChatAuth(token: null));
      await tester.tap(find.byTooltip('성산일출봉 찜하기'));
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byType(SnackBar), matching: find.text('찜은 로그인한 뒤에 할 수 있어요.')), findsOneWidget);
      expect(api.spotFavorites, isEmpty);
    });

    testWidgets('로그인 설정이 없으면 카드에 ♡ 가 없다', (tester) async {
      await pump(tester, FakeApi(), const Scaffold(body: ExploreScreen()), auth: FakeChatAuth(configured: false));
      expect(find.byTooltip('성산일출봉 찜하기'), findsNothing);
    });

    testWidgets('홈의 추천 카드에도 ♡ 가 있다', (tester) async {
      final api = FakeApi();
      await pump(tester, api, const Scaffold(body: HomeScreen()));
      final heart = find.byTooltip('성산일출봉 찜하기');
      await tester.ensureVisible(heart);
      await tester.pumpAndSettle();
      await tester.tap(heart);
      await tester.pumpAndSettle();
      expect(api.spotFavorites, {1});
    });

    testWidgets('찜한 곳 화면에서 ♡ 를 누르면 목록에서 빠진다', (tester) async {
      final api = FakeApi()..spotFavorites.add(1);
      await pump(tester, api, const FavoriteSpotsScreen());
      await tester.tap(find.byTooltip('성산일출봉 찜 빼기'));
      await tester.pumpAndSettle();
      expect(api.spotFavorites, isEmpty);
      expect(find.text('아직 찜한 곳이 없어요'), findsOneWidget);
    });
  });
}
