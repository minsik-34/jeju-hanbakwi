// 제철 달력: 계산(순수 함수) · 컨트롤러 · 화면.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/app_scope.dart';
import 'package:jeju_hanbakwi/controllers/local_controller.dart';
import 'package:jeju_hanbakwi/local.dart';
import 'package:jeju_hanbakwi/models/local.dart';
import 'package:jeju_hanbakwi/screens/local_screen.dart';
import 'package:jeju_hanbakwi/theme.dart';

import 'support.dart';

Product product(String id, String name, List<int> months) =>
    Product(id: id, name: name, kind: '과일', area: '서귀포', months: months, note: '');

List<bool> cells(List<int> on) => [for (var m = 1; m <= 12; m++) on.contains(m)];

void main() {
  final products = [
    product('tangerine', '노지 감귤', [10, 11, 12, 1]),
    product('hallabong', '한라봉', [12, 1, 2, 3]),
    product('blackpork', '흑돼지', [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]),
    product('none', '제철 없음', []),
  ];

  group('계산', () {
    test('seasonRows: 12칸, 빈 것과 연중도 남긴다', () {
      final rows = seasonRows(products);
      expect(rows, hasLength(4));
      expect([for (var i = 0; i < 12; i++) if (rows[0].cells[i]) i + 1], [1, 10, 11, 12]);
      expect(rows[2].allYear, isTrue);
      expect(rows[3].cells.any((c) => c), isFalse);
      expect(rows[3].allYear, isFalse);
    });

    test('inSeason: 그 달 제철만, 연중은 뺀다, 해를 넘는 달도', () {
      final rows = seasonRows(products);
      expect(inSeason(rows, 12).map((r) => r.id), ['tangerine', 'hallabong']);
      expect(inSeason(rows, 1).map((r) => r.id), ['tangerine', 'hallabong']);
      expect(inSeason(rows, 7), isEmpty);
    });

    test('sortForMonth: 제철을 위로, 나머지는 원래 순서, 원본은 그대로', () {
      final rows = seasonRows(products);
      expect(sortForMonth(rows, 3).map((r) => r.id), ['hallabong', 'tangerine', 'blackpork', 'none']);
      expect(rows.map((r) => r.id), ['tangerine', 'hallabong', 'blackpork', 'none']);
    });

    test('seasonSpans: 해를 넘는 겨울은 한 구간, 떨어진 달은 여러 구간', () {
      expect(seasonSpans(cells([10, 11, 12, 1])), [(from: 10, to: 1)]);
      expect(seasonSpans(cells([12, 1, 2, 3])), [(from: 12, to: 3)]);
      expect(seasonSpans(cells([3, 4, 9])), [(from: 3, to: 4), (from: 9, to: 9)]);
      expect(seasonSpans(cells([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11])), [(from: 1, to: 11)]);
    });

    test('seasonSpans: 연중이거나 비면 빈 목록', () {
      expect(seasonSpans(cells([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12])), isEmpty);
      expect(seasonSpans(cells([])), isEmpty);
    });
  });

  group('컨트롤러', () {
    test('start 가 특산품 전체를 불러오고, 서버가 꺼지면 error', () async {
      final api = FakeApi();
      final c = LocalController(api: api, month: 11);
      await c.start();
      expect(c.products.data?.items, hasLength(3));
      api.failProducts = true;
      await c.products.load();
      expect(c.products.error, isNotNull);
      c.dispose();
    });
  });

  group('화면', () {
    Future<void> pump(WidgetTester tester, FakeApi api) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final shell = ShellController();
      addTearDown(shell.dispose);
      await tester.pumpWidget(
        AppScope(
          api: api,
          auth: FakeChatAuth(),
          shell: shell,
          child: MaterialApp(theme: buildTheme(), home: const Scaffold(body: LocalScreen(month: 12))),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('이번 달 제철 요약과 달력 제목', (tester) async {
      await pump(tester, FakeApi());
      expect(find.text('제철 달력'), findsOneWidget);
      expect(find.text('12월 제철: 노지 감귤, 한라봉'), findsOneWidget); // 흑돼지(연중)는 요약에서 빠짐
    });

    testWidgets('칸을 누르면 그 달로 바뀐다', (tester) async {
      final api = FakeApi();
      await pump(tester, api);
      await tester.tap(find.byTooltip('한라봉 2월: 제철'));
      await tester.pumpAndSettle();
      expect(api.seasonMonths.last, 2);
      expect(find.text('2월 제철: 한라봉'), findsOneWidget);
    });

    testWidgets('특산품을 못 받으면 오류 + 다시 시도, 화면은 살아 있음', (tester) async {
      final api = FakeApi()..failProducts = true;
      await pump(tester, api);
      expect(find.text('제철 달력'), findsOneWidget);
      expect(find.text('다시 시도'), findsOneWidget);
      api.failProducts = false;
      await tester.tap(find.text('다시 시도'));
      await tester.pumpAndSettle();
      expect(find.text('12월 제철: 노지 감귤, 한라봉'), findsOneWidget);
    });
  });
}
