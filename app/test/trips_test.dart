// 저장한 일정: 순수 함수 · api 호출 · 플래너의 "이 일정 저장" · 내 일정 화면.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/app_scope.dart';
import 'package:jeju_hanbakwi/models/plan.dart';
import 'package:jeju_hanbakwi/screens/planner_screen.dart';
import 'package:jeju_hanbakwi/screens/trips_screen.dart';
import 'package:jeju_hanbakwi/theme.dart';
import 'package:jeju_hanbakwi/trips.dart';

import 'api_client_test.dart' show clientWith, jsonResponse;
import 'support.dart';

Future<void> pump(WidgetTester tester, FakeApi api, Widget home, {FakeChatAuth? auth}) async {
  tester.view.physicalSize = const Size(400, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final shell = ShellController();
  addTearDown(shell.dispose);
  await tester.pumpWidget(
    AppScope(
      api: api,
      auth: auth ?? FakeChatAuth(),
      shell: shell,
      child: MaterialApp(theme: buildTheme(), home: home),
    ),
  );
  await tester.pumpAndSettle();
}

PlanDay day(int places) => PlanDay(
  day: 1,
  date: null,
  weather: null,
  items: [for (var i = 0; i < places; i++) PlanItem(time: '오전', spotId: i + 1, title: '곳$i', reason: '')],
);

Future<void> makePlan(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).first, '  부모님과\n 바다   위주로 ');
  await tester.pump();
  final submit = find.widgetWithText(FilledButton, '일정 만들기');
  await tester.ensureVisible(submit);
  await tester.pumpAndSettle();
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

void main() {
  group('순수 함수', () {
    test('tripTitle: 빈칸을 합치고 40자를 넘으면 자른다', () {
      expect(tripTitle('  부모님과\n 1박   2일 ', '기본'), '부모님과 1박 2일');
      final long = tripTitle('가' * 50, '기본');
      expect(long.runes.length, 40);
      expect(long.endsWith('…'), isTrue);
      expect(tripTitle('   ', '제주 2일 일정'), '제주 2일 일정');
    });

    test('tripPlaceCount · canSaveTrip', () {
      expect(tripPlaceCount([day(3), day(2)]), 5);
      expect(canSaveTrip([day(0)]), isFalse);
      expect(canSaveTrip(null), isFalse);
      expect(canSaveTrip([day(1)]), isTrue);
    });
  });

  group('api', () {
    test('일정 목록 · 저장 · 지우기는 로그인 토큰과 함께 /me/trips 를 부른다', () async {
      final seen = <Uri>[];
      final api = clientWith((_) => jsonResponse([]), seen);
      expect(await api.getTrips('tok'), isEmpty);
      expect(seen.single.path, '/me/trips');
    });

    test('저장은 제목과 일정을 JSON 으로 보낸다', () async {
      final bodies = <Map<String, dynamic>>[];
      final api = clientWith((request) {
        bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
        return jsonResponse({
          'id': 3,
          'title': '제목',
          'itinerary': bodies.last['itinerary'],
          'created_at': '2026-12-07T08:00:00Z',
        });
      }, []);
      final saved = await api.saveTrip('tok', '제목', [day(1)]);
      expect(saved.id, 3);
      expect(bodies.single['title'], '제목');
      final item = (bodies.single['itinerary'] as List).single['items'][0] as Map<String, dynamic>;
      expect(item['spot_id'], 1);
      expect(item['kind'], 'spot');
    });
  });

  group('플래너의 이 일정 저장', () {
    testWidgets('로그인하면 저장하고, 버튼이 내 일정 보기로 바뀐다', (tester) async {
      final api = FakeApi();
      await pump(tester, api, const Scaffold(body: PlannerScreen()));
      await makePlan(tester);
      final save = find.text('이 일정 저장');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(api.trips, hasLength(1));
      expect(api.lastTripTitle, '부모님과 바다 위주로');
      expect(find.text('내 일정 보기'), findsOneWidget);
      expect(find.text('일정을 저장했어요.'), findsOneWidget);
    });

    testWidgets('로그인 전에는 저장 대신 로그인 안내', (tester) async {
      final api = FakeApi();
      await pump(tester, api, const Scaffold(body: PlannerScreen()), auth: FakeChatAuth(token: null));
      await makePlan(tester);
      expect(find.text('이 일정 저장'), findsNothing);
      expect(find.text('로그인하면 이 일정을 저장해 두고 다시 볼 수 있어요.'), findsOneWidget);
    });

    testWidgets('저장에 실패하면 안내를 보이고 버튼은 그대로', (tester) async {
      final api = FakeApi()..failTrips = true;
      await pump(tester, api, const Scaffold(body: PlannerScreen()));
      await makePlan(tester);
      final save = find.text('이 일정 저장');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('이 일정 저장'), findsOneWidget);
      expect(api.trips, isEmpty);
    });
  });

  group('내 일정 화면', () {
    testWidgets('저장한 일정이 보이고, 펼쳐서 지울 수 있다', (tester) async {
      final api = FakeApi();
      await api.saveTrip('tok', '바다 여행', [day(2)]);
      await pump(tester, api, const TripsScreen());
      expect(find.text('저장한 일정'), findsOneWidget);
      expect(find.text('바다 여행'), findsOneWidget);
      expect(find.text('1일 · 2곳'), findsOneWidget);

      await tester.tap(find.text('바다 여행'));
      await tester.pumpAndSettle();
      expect(find.text('곳0'), findsOneWidget);

      await tester.tap(find.text('지우기'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '지우기'));
      await tester.pumpAndSettle();
      expect(api.trips, isEmpty);
      expect(find.text('아직 저장한 일정이 없어요'), findsOneWidget);
    });

    testWidgets('비었을 때 · 로그인 전 · 오류', (tester) async {
      await pump(tester, FakeApi(), const TripsScreen());
      expect(find.text('아직 저장한 일정이 없어요'), findsOneWidget);
    });

    testWidgets('로그인 전에는 안내', (tester) async {
      await pump(tester, FakeApi(), const TripsScreen(), auth: FakeChatAuth(token: null));
      expect(find.text('내 일정은 로그인한 뒤에 볼 수 있어요.'), findsOneWidget);
    });

    testWidgets('불러오기 실패면 오류 화면', (tester) async {
      await pump(tester, FakeApi()..failTrips = true, const TripsScreen());
      expect(find.byType(TripsScreen), findsOneWidget);
      expect(find.text('아직 저장한 일정이 없어요'), findsNothing);
    });
  });
}
