// 앱 전체를 띄우고 언어 버튼으로 바꾸면 탭 이름이 그 언어로 바뀌는지 봅니다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/app.dart';

import 'support.dart';

Future<void> pickLanguage(WidgetTester tester, String label) async {
  await tester.tap(find.byIcon(Icons.language));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('언어 버튼으로 영어 · 일본어 · 중국어 · 한국어를 오간다', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final auth = FakeChatAuth();
    addTearDown(auth.dispose);
    await tester.pumpWidget(JejuApp(api: FakeApi(), auth: auth));
    await tester.pumpAndSettle();

    // 처음은 한국어
    expect(find.text('탐색'), findsOneWidget);

    await pickLanguage(tester, 'English');
    expect(find.text('Explore'), findsOneWidget);
    expect(find.text('탐색'), findsNothing);

    await pickLanguage(tester, '日本語');
    expect(find.text('探す'), findsOneWidget);

    await pickLanguage(tester, '中文');
    expect(find.text('探索'), findsOneWidget);

    await pickLanguage(tester, '한국어');
    expect(find.text('탐색'), findsOneWidget);
  });
}
