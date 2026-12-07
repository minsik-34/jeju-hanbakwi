// 홈의 "이달의 추천 술": 제철 특산품과 어울리는 술. 제철 달은 오늘 달에 맞춰 만듭니다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/app_scope.dart';
import 'package:jeju_hanbakwi/local.dart';
import 'package:jeju_hanbakwi/models/local.dart';
import 'package:jeju_hanbakwi/screens/home_screen.dart';
import 'package:jeju_hanbakwi/theme.dart';

import 'support.dart';

/// 오늘 달은 제철이고 한 달만 빠지는 특산품(연중이 아니어야 제철로 셉니다) + 그 안주가 있는 술.
class PairApi extends FakeApi {
  PairApi({this.withDrink = true});
  final bool withDrink;

  @override
  Future<ProductList> getProducts() async {
    if (failProducts) throw offline;
    final off = currentMonth() % 12 + 1;
    return ProductList.fromJson({
      'notice': '',
      'month': null,
      'items': [
        {'id': 'okdom', 'name': '옥돔', 'kind': '수산물', 'area': '서귀포', 'months': [for (final m in months) if (m != off) m], 'note': ''},
      ],
    });
  }

  @override
  Future<DrinkList> getDrinks() async {
    if (!withDrink) return const DrinkList(notice: '', items: []);
    return DrinkList.fromJson({
      'notice': '',
      'items': [
        {'id': 'omegi', 'name': '오메기술', 'kind': '맑은 술', 'strength': '', 'story': '', 'taste': '', 'pairing': ['옥돔구이']},
      ],
    });
  }
}

Future<ShellController> pumpHome(WidgetTester tester, FakeApi api) async {
  tester.view.physicalSize = const Size(400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final shell = ShellController();
  addTearDown(shell.dispose);
  await tester.pumpWidget(
    AppScope(api: api, auth: FakeChatAuth(), shell: shell, child: MaterialApp(theme: buildTheme(), home: const Scaffold(body: HomeScreen()))),
  );
  await tester.pumpAndSettle();
  return shell;
}

void main() {
  testWidgets('제철 특산품과 어울리는 술을 보여 주고, 누르면 술 · 특산품 탭으로 간다', (tester) async {
    final shell = await pumpHome(tester, PairApi());
    final title = '${currentMonth()}월의 추천 술';
    final heading = find.text(title);
    await tester.ensureVisible(heading);
    await tester.pumpAndSettle();
    expect(heading, findsOneWidget);
    expect(find.text('오메기술'), findsOneWidget);
    expect(find.text('옥돔구이 · 지금 제철인 옥돔'), findsOneWidget);
    await tester.tap(find.text('오메기술'));
    await tester.pumpAndSettle();
    expect(shell.tab, ShellController.localTab);
  });

  testWidgets('어울리는 술이 없으면 이 부분만 숨긴다', (tester) async {
    await pumpHome(tester, PairApi(withDrink: false));
    expect(find.text('${currentMonth()}월의 추천 술'), findsNothing);
  });

  testWidgets('특산품을 못 불러와도 홈은 그대로, 추천 술만 숨는다', (tester) async {
    await pumpHome(tester, PairApi()..failProducts = true);
    expect(find.text('${currentMonth()}월의 추천 술'), findsNothing);
    expect(find.text('지금 가기 좋은 곳'), findsWidgets);
  });
}
