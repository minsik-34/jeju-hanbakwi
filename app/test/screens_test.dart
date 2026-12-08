// 화면 시험: 웹에서 확인한 흐름을 앱에서도 같은 결과로 보여 주는지 봅니다. 서버 대신 FakeApi 를 꽂습니다.
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/app.dart';
import 'package:jeju_hanbakwi/app_scope.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/models/spot.dart';
import 'package:jeju_hanbakwi/screens/local_screen.dart';
import 'package:jeju_hanbakwi/screens/planner_screen.dart';
import 'package:jeju_hanbakwi/screens/spot_detail_screen.dart';
import 'package:jeju_hanbakwi/theme.dart';
import 'package:jeju_hanbakwi/widgets/spot_image.dart';

import 'support.dart';

/// 휴대폰 크기(하단 탭)로 앱 전체를 띄웁니다.
Future<void> pumpApp(
  WidgetTester tester,
  FakeApi api, {
  FakeChatAuth? auth,
}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final activeAuth = auth ?? FakeChatAuth();
  addTearDown(activeAuth.dispose);
  await tester.pumpWidget(JejuApp(api: api, auth: activeAuth));
  await tester.pumpAndSettle();
}

/// 화면 하나만 AppScope 와 함께 띄웁니다.
Future<void> pumpScreen(WidgetTester tester, FakeApi api, Widget screen, {FakeChatAuth? auth}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final shell = ShellController();
  addTearDown(shell.dispose);
  await tester.pumpWidget(
    AppScope(
      api: api,
      auth: auth ?? FakeChatAuth(),
      shell: shell,
      child: MaterialApp(
        theme: buildTheme(),
        home: Scaffold(body: screen),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// 술 · 특산품 화면의 세로 목록(달 칩 줄도 가로로 넘기는 목록이라, 어느 쪽을 넘길지 정해 줍니다).
Finder get page => find.byType(Scrollable).first;

/// 세로로 넘겨 [target] 이 보이게 합니다. [delta] 가 음수면 위로.
Future<void> scrollTo(
  WidgetTester tester,
  Finder target, {
  double delta = 300,
}) => tester.scrollUntilVisible(target, delta, scrollable: page);

void main() {
  group('홈 · 탐색', () {
    testWidgets('홈: 인사 · 테마 칩 · 추천 카드, 하단 탭 5칸', (tester) async {
      await pumpApp(tester, FakeApi());
      expect(find.text(Brand.greeting), findsOneWidget);
      expect(find.text('테마로 찾기'), findsOneWidget);
      expect(find.text('성산일출봉'), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(5));
      expect(find.text('술 · 특산품'), findsOneWidget);
    });

    testWidgets('홈 인사말은 좁은 휴대폰(폭 320)에서도 한 줄이고 화면 안에 들어간다', (tester) async {
      await pumpApp(tester, FakeApi());
      tester.view.physicalSize = const Size(320, 900);
      await tester.pumpAndSettle();
      final box = find.ancestor(of: find.text(Brand.greeting), matching: find.byType(FittedBox));
      final rect = tester.getRect(box);
      expect(rect.right, lessThanOrEqualTo(320));
      expect(rect.height, lessThan(40)); // 두 줄이면 40 을 넘습니다.
    });

    testWidgets('홈의 제철 미리보기에서 제주 술 · 특산품 화면으로 이동한다', (tester) async {
      await pumpApp(tester, FakeApi());
      await scrollTo(tester, find.widgetWithText(TextButton, '더 보기'));
      expect(find.textContaining('월의 제주 발견'), findsOneWidget);
      expect(find.text('노지 감귤'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, '더 보기'));
      await tester.pumpAndSettle();

      expect(find.text('제주 술 · 특산품'), findsOneWidget);
      expect(find.textContaining('월의 꽃과 제철'), findsOneWidget);
    });

    testWidgets('홈에서 검색하면 탐색 탭에서 그 검색어로 거른다', (tester) async {
      await pumpApp(tester, FakeApi());
      await tester.enterText(find.byType(TextField).first, '폭포');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('총 1곳'), findsOneWidget);
      expect(find.text('천지연폭포'), findsWidgets);
    });

    testWidgets('홈의 테마 칩 → 탐색에서 그 테마가 골라지고, 다시 누르면 풀린다', (tester) async {
      await pumpApp(tester, FakeApi());
      await tester.tap(find.widgetWithText(ChoiceChip, '바다').first);
      await tester.pumpAndSettle();
      expect(find.text('총 2곳'), findsOneWidget);

      // 탐색 화면의 '바다' 칩(선택됨)을 다시 누르면 전체
      await tester.tap(find.widgetWithText(ChoiceChip, '바다'));
      await tester.pumpAndSettle();
      expect(find.text('총 3곳'), findsOneWidget);
    });

    testWidgets('탐색: 맞는 곳이 없으면 결과 없음 안내', (tester) async {
      await pumpApp(tester, FakeApi());
      await tester.tap(find.byIcon(Icons.explore_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '없는이름');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('조건에 맞는 장소가 없어요'), findsOneWidget);
    });

    testWidgets('탐색: 목록 끝의 더 보기를 누르면 다음 쪽이 이어진다', (tester) async {
      final spots = List.generate(25, (i) => Spot.fromJson(spotJson(id: i + 1, title: '장소 ${i + 1}')));
      await pumpApp(tester, FakeApi(spots: spots));
      await tester.tap(find.byIcon(Icons.explore_outlined));
      await tester.pumpAndSettle();
      expect(find.text('총 25곳'), findsOneWidget); // 전체 개수는 서버가 알려 줌

      await tester.scrollUntilVisible(find.text('더 보기'), 400, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text('더 보기'));
      await tester.pumpAndSettle();
      expect(find.text('더 보기'), findsNothing); // 끝까지 받으면 버튼이 사라짐
    });

    testWidgets('탐색 지도에서 마커를 누르면 장소 상세를 연다', (tester) async {
      await pumpApp(tester, FakeApi(spots: [sampleSpots().first]));
      await tester.tap(find.byIcon(Icons.explore_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('지도'));
      await tester.pump();

      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);

      await tester.tap(find.byTooltip('성산일출봉'));
      await tester.pumpAndSettle();
      expect(find.text('제주특별자치도 서귀포시 성산읍 일출로 284-12'), findsOneWidget);
    });

    testWidgets('AI 플래너에서 요청을 제출하면 일정을 보여 준다', (tester) async {
      await pumpApp(tester, FakeApi());
      await tester.tap(find.byIcon(Icons.auto_awesome_outlined));
      await tester.pumpAndSettle();

      expect(find.text('어떤 여행을 원하세요?'), findsOneWidget);
      // 술 · 특산품 선택 칸이 생겨 예시는 조금 내려야 보입니다.
      await tester.ensureVisible(find.text('부모님과 많이 걷지 않는 코스'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('부모님과 많이 걷지 않는 코스'));
      await tester.pump();
      await tester.ensureVisible(find.widgetWithText(FilledButton, '일정 만들기'));
      await tester.tap(find.widgetWithText(FilledButton, '일정 만들기'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('간단 추천'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(PlannerScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('간단 추천'), findsOneWidget);
      expect(find.text('바다와 숲을 둘러보는 일정이에요.'), findsOneWidget);
      expect(find.text('성산일출봉'), findsWidgets);
    });

    testWidgets('주제 상담에서 질문을 보내면 제주 전통주 답변을 보여 준다', (tester) async {
      final api = FakeApi();
      await pumpApp(tester, api);
      await tester.tap(find.byIcon(Icons.chat_bubble_outline));
      await tester.pumpAndSettle();

      expect(find.text('제주 전통주 · 특산품 상담'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '오메기술은 어떤 술이야?');
      await tester.tap(find.byTooltip('질문 보내기'));
      await tester.pumpAndSettle();

      expect(find.text('오메기술은 빙떡과 잘 어울려요.'), findsOneWidget);
      expect(api.lastChatMessages.single.content, '오메기술은 어떤 술이야?');
    });

    testWidgets('처음 로그인하면 동의서 → 두 항목 체크해야 버튼이 켜짐 → 동의 → 상담', (tester) async {
      final api = FakeApi()..consentAgreed = false;
      await pumpApp(tester, api);
      await tester.tap(find.byIcon(Icons.chat_bubble_outline));
      await tester.pumpAndSettle();

      expect(find.text(Brand.consentTitle), findsOneWidget);
      // 동의서 글이 길어 휴대폰 화면에서는 버튼까지 내려야 보입니다.
      await scrollTo(tester, find.widgetWithText(FilledButton, '동의하고 시작하기'));
      FilledButton agreeButton() => tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, '동의하고 시작하기'),
      );
      expect(agreeButton().onPressed, isNull);

      await tester.tap(find.text(Brand.consentPrivacyItem));
      await tester.pumpAndSettle();
      expect(agreeButton().onPressed, isNull);

      await tester.tap(find.text(Brand.consentOver14Item));
      await tester.pumpAndSettle();
      expect(agreeButton().onPressed, isNotNull);

      await tester.tap(find.text('동의하고 시작하기'));
      await tester.pumpAndSettle();
      expect(api.agreeCalls, 1);
      expect(find.text(Brand.consentTitle), findsNothing);
      expect(find.byTooltip('질문 보내기'), findsOneWidget);
    });

    testWidgets('"모두 동의" 하나로 두 항목이 함께 체크된다', (tester) async {
      final api = FakeApi()..consentAgreed = false;
      await pumpApp(tester, api);
      await tester.tap(find.byIcon(Icons.chat_bubble_outline));
      await tester.pumpAndSettle();

      await scrollTo(tester, find.widgetWithText(FilledButton, '동의하고 시작하기'));
      await tester.tap(find.text('모두 동의합니다'));
      await tester.pumpAndSettle();
      final agree = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, '동의하고 시작하기'),
      );
      expect(agree.onPressed, isNotNull);
    });

    testWidgets('답을 받은 뒤 "대화 저장" → 기록 목록 → 열어 보기 → 지우기', (tester) async {
      final api = FakeApi();
      await pumpApp(tester, api);
      await tester.tap(find.byIcon(Icons.chat_bubble_outline));
      await tester.pumpAndSettle();

      OutlinedButton saveButton() => tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, '대화 저장'));
      expect(saveButton().onPressed, isNull); // 아직 답이 없음
      await scrollTo(tester, find.textContaining('아직 저장한 대화가 없어요'));

      await tester.enterText(find.byType(TextField).last, '오메기술은 어떤 술이야?');
      await tester.tap(find.byTooltip('질문 보내기'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.widgetWithText(OutlinedButton, '대화 저장'));
      await tester.tap(find.widgetWithText(OutlinedButton, '대화 저장'));
      await tester.pumpAndSettle();
      expect(find.text('대화를 저장했어요.'), findsOneWidget);
      expect(api.chatLogs.single.messages, hasLength(2));

      final item = find.text('12월 4일 13:40');
      await scrollTo(tester, item);
      await tester.tap(item);
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('닫기'));
      expect(find.text('닫기'), findsOneWidget);

      await tester.tap(find.byTooltip('오메기술은 어떤 술이야? 지우기'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '지우기'));
      await tester.pumpAndSettle();
      expect(api.chatLogs, isEmpty);
      expect(find.text('닫기'), findsNothing);
      expect(find.text('기록을 지웠어요.'), findsOneWidget);
    });

    testWidgets('동의 철회 → 확인하면 다시 동의서', (tester) async {
      final api = FakeApi();
      await pumpApp(tester, api);
      await tester.tap(find.byIcon(Icons.chat_bubble_outline));
      await tester.pumpAndSettle();

      await tester.tap(find.text('동의 철회'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '철회'));
      await tester.pumpAndSettle();

      expect(api.withdrawCalls, 1);
      expect(find.text(Brand.consentTitle), findsOneWidget);
    });

    testWidgets('회원 탈퇴 → 확인하면 서버에서 지우고 로그아웃', (tester) async {
      final api = FakeApi();
      final auth = FakeChatAuth();
      await pumpApp(tester, api, auth: auth);
      await tester.tap(find.byIcon(Icons.chat_bubble_outline));
      await tester.pumpAndSettle();

      // 취소하면 아무것도 지우지 않습니다.
      await tester.tap(find.text('회원 탈퇴'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, '취소'));
      await tester.pumpAndSettle();
      expect(api.deleteAccountCalls, 0);

      await tester.tap(find.text('회원 탈퇴'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '탈퇴하기'));
      await tester.pumpAndSettle();
      expect(api.deleteAccountCalls, 1);
      expect(auth.token, isNull);
      expect(find.text('탈퇴했어요. 그동안 이용해 주셔서 고마워요.'), findsOneWidget);
    });

    testWidgets('회원 탈퇴가 실패하면 로그인은 그대로 + 안내', (tester) async {
      final api = FakeApi()..failDeleteAccount = true;
      final auth = FakeChatAuth();
      await pumpApp(tester, api, auth: auth);
      await tester.tap(find.byIcon(Icons.chat_bubble_outline));
      await tester.pumpAndSettle();

      await tester.tap(find.text('회원 탈퇴'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '탈퇴하기'));
      await tester.pumpAndSettle();
      expect(auth.token, isNotNull);
      expect(find.text('서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.'), findsOneWidget);
    });

    testWidgets('동의 상태를 못 불러오면 오류 + 다시 시도', (tester) async {
      final api = FakeApi()..failConsent = true;
      await pumpApp(tester, api);
      await tester.tap(find.byIcon(Icons.chat_bubble_outline));
      await tester.pumpAndSettle();
      expect(find.text('다시 시도'), findsOneWidget);

      api.failConsent = false;
      await tester.tap(find.text('다시 시도'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('질문 보내기'), findsOneWidget);
    });

    testWidgets('로그아웃 후 다시 로그인하면 이전 대화가 남지 않는다', (tester) async {
      final auth = FakeChatAuth();
      await pumpApp(tester, FakeApi(), auth: auth);
      await tester.tap(find.byIcon(Icons.chat_bubble_outline));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '이전 계정의 질문');
      await tester.tap(find.byTooltip('질문 보내기'));
      await tester.pumpAndSettle();
      expect(find.text('이전 계정의 질문'), findsOneWidget);

      await auth.signOut();
      await tester.pumpAndSettle();
      await auth.signInWithGoogle();
      await tester.pumpAndSettle();

      expect(find.text('이전 계정의 질문'), findsNothing);
      expect(find.text('오메기술은 빙떡과 잘 어울려요.'), findsNothing);
    });

    testWidgets('서버가 꺼져 있으면 오류 + 다시 시도, 켜고 누르면 복구', (tester) async {
      final api = FakeApi()..failSpots = true;
      await pumpApp(tester, api);
      expect(find.text(Brand.greeting), findsOneWidget); // 화면은 죽지 않음
      expect(find.textContaining('서버에 연결할 수 없어요'), findsOneWidget);

      api.failSpots = false;
      await tester.tap(find.text('다시 시도'));
      await tester.pumpAndSettle();
      expect(find.text('성산일출봉'), findsOneWidget);
    });

    testWidgets('카드를 누르면 상세, 태그를 누르면 탐색에서 그 테마로', (tester) async {
      await pumpApp(tester, FakeApi());
      await tester.ensureVisible(find.text('성산일출봉'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('성산일출봉'));
      await tester.pumpAndSettle();
      expect(find.text('제주특별자치도 서귀포시 성산읍 일출로 284-12'), findsOneWidget);
      expect(find.text('#오름'), findsOneWidget);

      await tester.tap(find.text('#오름'));
      await tester.pumpAndSettle();
      expect(find.text('총 1곳'), findsOneWidget); // 오름 태그는 성산일출봉 한 곳
    });
  });

  group('상세', () {
    testWidgets('번호로 열면 서버에서 불러오고, 사진 출처는 사진이 있을 때만', (tester) async {
      final api = FakeApi();
      await pumpScreen(tester, api, const SpotDetailScreen(spotId: 2));
      expect(find.text('천지연폭포'), findsOneWidget);
      expect(find.textContaining('사진:'), findsNothing);
    });

    testWidgets('없는 번호면 "찾을 수 없어요"', (tester) async {
      await pumpScreen(tester, FakeApi(), const SpotDetailScreen(spotId: 999));
      expect(find.text('이 장소를 찾을 수 없어요'), findsOneWidget);
    });

    testWidgets('서버가 꺼져 있으면 오류 + 다시 시도', (tester) async {
      await pumpScreen(
        tester,
        FakeApi()..failSpots = true,
        const SpotDetailScreen(spotId: 1),
      );
      expect(find.text('다시 시도'), findsOneWidget);
    });
  });

  group('술 · 특산품', () {
    testWidgets('로그인했으면 찜한 것은 꽉 찬 ♡, 누르면 찜하기', (tester) async {
      final api = FakeApi()..favorites.add('product:tangerine');
      await pumpScreen(tester, api, const LocalScreen(month: 11));
      expect(find.byTooltip('노지 감귤 찜 빼기'), findsOneWidget);

      final gosori = find.byTooltip('고소리술 찜하기');
      await scrollTo(tester, gosori);
      await tester.tap(gosori);
      await tester.pumpAndSettle();
      expect(find.byTooltip('고소리술 찜 빼기'), findsOneWidget);
      expect(api.favorites.where((k) => k.startsWith('drink:')), hasLength(1));
    });

    testWidgets('로그인 전에 ♡ 를 누르면 찜하지 않고 로그인 안내', (tester) async {
      final api = FakeApi();
      await pumpScreen(tester, api, const LocalScreen(month: 11), auth: FakeChatAuth(token: null));
      await scrollTo(tester, find.byTooltip('노지 감귤 찜하기'));
      await tester.tap(find.byTooltip('노지 감귤 찜하기'));
      await tester.pumpAndSettle();
      expect(find.text('찜은 로그인한 뒤에 할 수 있어요.'), findsOneWidget);
      expect(find.text('로그인하러 가기'), findsOneWidget);
      expect(api.favorites, isEmpty);
      expect(api.lastFavoriteToken, isNull);
    });

    testWidgets('맨 위 안내 → 고른 달의 제철 → 전통주 → 양조장', (tester) async {
      await pumpScreen(tester, FakeApi(), const LocalScreen(month: 11));
      expect(find.text(notice), findsOneWidget);
      expect(find.text('알기 — 11월의 꽃과 제철'), findsOneWidget);
      expect(find.text('노지 감귤'), findsNWidgets(2)); // 제철 달력의 줄 + 아래 제철 카드
      expect(find.text('10 · 11 · 12 · 1월'), findsOneWidget);
      expect(find.text('연중'), findsNWidgets(2)); // 제철 달력의 줄 + 아래 제철 카드

      await scrollTo(tester, find.text('어울리는 음식: 돔베고기, 방어회'));
      expect(find.text('어울리는 음식: 돔베고기, 방어회'), findsOneWidget);
      await scrollTo(tester, find.text('시트러스'));
      expect(find.text('경험하기 — 양조장'), findsOneWidget);
    });

    testWidgets('특산품: 사진이 있으면 사진 · 출처 · 예시 안내, 없으면 출처 없음', (tester) async {
      await pumpScreen(tester, FakeApi(), const LocalScreen(month: 11));
      // 테스트에서는 진짜 네트워크가 없어 사진을 못 받으므로 대체 그림이 보입니다(오류로 멈추지 않음).
      expect(find.byType(NetworkPhoto), findsOneWidget); // 감귤만 사진 주소가 있음
      expect(find.text('사진: Wikimedia Commons · CC0'), findsOneWidget);
      expect(
        find.text('사진은 그 지역에서 찍은 것이 아니라 같은 종류의 예시 사진입니다.'),
        findsOneWidget,
      );
    });

    testWidgets('달 칩을 누르면 그 달로 바뀌고, 없는 달은 결과 없음 안내', (tester) async {
      await pumpScreen(tester, FakeApi(), const LocalScreen(month: 11));
      await tester.tap(find.widgetWithText(ChoiceChip, '4월'));
      await tester.pumpAndSettle();
      expect(find.text('알기 — 4월의 꽃과 제철'), findsOneWidget);
      expect(find.text('🌼 유채'), findsOneWidget);

      // 달 칩 줄을 옆으로 넘겨 7월이 다 보이게 한 뒤 누릅니다.
      await tester.drag(
        find.widgetWithText(ChoiceChip, '4월'),
        const Offset(-200, 0),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, '7월'));
      await tester.pumpAndSettle();
      expect(find.text('7월에 맞는 꽃과 특산품이 없어요'), findsOneWidget);
    });

    testWidgets('"이 술을 빚는 곳 보기" → 그 술의 양조장만, "모든 양조장 보기" → 전부', (tester) async {
      await pumpScreen(tester, FakeApi(), const LocalScreen(month: 11));
      final button = find.text('이 술을 빚는 곳 보기 →').last; // 감귤 와인
      await scrollTo(tester, button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      // 누르면 양조장 부분으로 저절로 내려가, 넘기지 않아도 제목이 보여야 합니다.
      expect(find.text('경험하기 — 양조장 (감귤 와인)').hitTestable(), findsOneWidget);
      await scrollTo(tester, find.text('시트러스'));
      expect(find.text('제주샘주'), findsNothing);

      await scrollTo(tester, find.text('모든 양조장 보기'), delta: -300);
      await tester.tap(find.text('모든 양조장 보기'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('제주샘주'));
      expect(find.text('시트러스'), findsOneWidget);
    });

    testWidgets('양조장 부분이 화면 아래 멀리 있어도 "빚는 곳 보기" 를 누르면 그곳으로 내려간다', (
      tester,
    ) async {
      await pumpScreen(tester, ManyDrinksApi(), const LocalScreen(month: 11));
      final first = find.text('이 술을 빚는 곳 보기 →').first; // 맨 위 술(감귤 와인)
      await scrollTo(tester, first);
      await tester.tap(first);
      await tester.pumpAndSettle();
      expect(find.text('경험하기 — 양조장 (감귤 와인)').hitTestable(), findsOneWidget);
      expect(find.text('시트러스').hitTestable(), findsOneWidget);
    });

    testWidgets('제철만 실패해도 전통주는 보이고, 그 자리에서 다시 시도', (tester) async {
      final api = FakeApi()..failSeason = true;
      await pumpScreen(tester, api, const LocalScreen(month: 11));
      expect(find.text('다시 시도'), findsOneWidget);
      expect(find.text(notice), findsOneWidget); // 안내는 전통주 응답에서

      api.failSeason = false;
      await tester.tap(find.text('다시 시도'));
      await tester.pumpAndSettle();
      expect(find.text('노지 감귤'), findsNWidgets(2)); // 제철 달력의 줄 + 아래 제철 카드
    });

    testWidgets('서버가 꺼져 있으면 세 부분 모두 오류지만 화면은 그대로', (tester) async {
      final api = FakeApi()
        ..failSeason = true
        ..failDrinks = true
        ..failBreweries = true;
      await pumpScreen(tester, api, const LocalScreen(month: 11));
      expect(find.text(Brand.localTitle), findsOneWidget);
      expect(find.text(notice), findsNothing);
      expect(find.text('다시 시도', skipOffstage: false), findsWidgets);
    });
  });
}
