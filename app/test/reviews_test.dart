// 관광지 후기: 입력 규칙 · api 호출 · 컨트롤러 · 화면.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/app_scope.dart';
import 'package:jeju_hanbakwi/controllers/reviews_controller.dart';
import 'package:jeju_hanbakwi/models/review.dart';
import 'package:jeju_hanbakwi/review_rules.dart';
import 'package:jeju_hanbakwi/screens/spot_detail_screen.dart';
import 'package:jeju_hanbakwi/theme.dart';

import 'api_client_test.dart' show clientWith, jsonResponse;
import 'support.dart';

MyReview review(int id, {int rating = 5, String body = '좋았어요', bool hidden = false}) => MyReview(
  id: id,
  author: '제주 여행자 000$id',
  rating: rating,
  body: body,
  createdAt: '2026-12-03T01:02:03+00:00',
  hidden: hidden,
);

Future<void> pumpDetail(WidgetTester tester, FakeApi api, {FakeChatAuth? auth}) async {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final shell = ShellController();
  addTearDown(shell.dispose);
  await tester.pumpWidget(
    AppScope(
      api: api,
      auth: auth ?? FakeChatAuth(),
      shell: shell,
      child: MaterialApp(theme: buildTheme(), home: const SpotDetailScreen(spotId: 1)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('입력 규칙', () {
    test('별점 · 빈 글 · 200자', () {
      expect(reviewProblem(0, '좋아요'), ReviewProblem.noRating);
      expect(reviewProblem(6, '좋아요'), ReviewProblem.noRating);
      expect(reviewProblem(5, '   '), ReviewProblem.noBody);
      expect(reviewProblem(5, '가' * 200), isNull);
      expect(reviewProblem(5, ' ${'가' * 200} '), isNull);
      expect(reviewProblem(5, '가' * 201), ReviewProblem.tooLong);
    });
    test('평균은 한 자리, 없으면 null', () {
      expect(averageText(4.25), '4.3');
      expect(averageText(null), isNull);
    });
  });

  group('api', () {
    test('getReviews 는 limit 과 cursor 를 보낸다', () async {
      final seen = <Uri>[];
      final api = clientWith((_) => jsonResponse({'items': [], 'total': 0, 'average': null, 'next_cursor': null}), seen);
      await api.getReviews(7);
      await api.getReviews(7, cursor: 'abc');
      expect(seen[0].path, '/spots/7/reviews');
      expect(seen[0].queryParameters, {'limit': '10'});
      expect(seen[1].queryParameters, {'limit': '10', 'cursor': 'abc'});
    });

    test('내 후기: 없으면(404) null, 다른 오류는 그대로', () async {
      final none = clientWith((_) => jsonResponse({'detail': '쓴 후기가 없어요.'}, 404), []);
      expect(await none.getMyReview('tok', 7), isNull);
      final denied = clientWith((_) => jsonResponse({'detail': '정지'}, 403), []);
      await expectLater(denied.getMyReview('tok', 7), throwsA(isA<ApiException>()));
    });

    test('saveReview 는 PUT 으로 별점과 글을 토큰과 함께 보낸다', () async {
      late String method, auth, body;
      final api = clientWith((request) {
        method = request.method;
        auth = request.headers['Authorization']!;
        body = request.body;
        return jsonResponse({'id': 1, 'author': 'a', 'rating': 5, 'body': '좋아요', 'created_at': 'x', 'hidden': false});
      }, []);
      final saved = await api.saveReview('tok', 7, 5, '좋아요');
      expect(method, 'PUT');
      expect(auth, 'Bearer tok');
      expect(body, contains('"rating":5'));
      expect(saved.hidden, isFalse);
    });
  });

  group('ReviewsController', () {
    test('목록 · 평균 · 더 보기(중복 없이)', () async {
      final api = FakeApi();
      for (var i = 1; i <= 12; i++) {
        api.reviews.add(review(i, rating: i.isEven ? 5 : 3));
      }
      final c = ReviewsController(api: api, spotId: 1);
      await c.load();
      expect(c.items, hasLength(10));
      expect(c.total, 12);
      expect(c.average, 4.0);
      expect(c.hasMore, isTrue);
      await c.loadMore();
      expect(c.items.map((r) => r.id).toSet(), hasLength(12));
      expect(c.hasMore, isFalse);
      c.dispose();
    });

    test('서버가 꺼지면 error, 다시 부르면 복구', () async {
      final api = FakeApi()..failReviews = true;
      final c = ReviewsController(api: api, spotId: 1);
      await c.load();
      expect(c.error, isNotNull);
      api.failReviews = false;
      await c.load();
      expect(c.error, isNull);
      c.dispose();
    });

    test('로그인 전에는 내 후기를 부르지 않고 쓰기도 막힌다', () async {
      final api = FakeApi();
      final c = ReviewsController(api: api, spotId: 1);
      await c.loadFor(null);
      expect(c.signedIn, isFalse);
      expect(await c.save(5, '좋아요'), isFalse);
      expect(api.reviews, isEmpty);
      c.dispose();
    });

    test('쓰기 → 고치기 → 지우기, 끝나면 목록과 내 후기가 새로 옴', () async {
      final api = FakeApi();
      final c = ReviewsController(api: api, spotId: 1);
      await c.load();
      await c.loadFor('tok');
      expect(c.mine, isNull);

      expect(await c.save(5, ' 처음 글 '), isTrue);
      expect(c.mine?.body, '처음 글'); // 공백은 잘라 보냄
      expect(c.total, 1);

      expect(await c.save(3, '고친 글'), isTrue);
      expect((c.mine?.rating, c.total), (3, 1)); // 한 사람 한 개

      expect(await c.remove(), isTrue);
      expect((c.mine, c.total), (null, 0));
      c.dispose();
    });

    test('쓰기가 실패하면 saveError, 목록은 그대로', () async {
      final api = FakeApi()..saveReviewError = const ApiException('010_reviews.sql 을 아직 실행하지 않았어요.', statusCode: 503);
      final c = ReviewsController(api: api, spotId: 1);
      await c.load();
      await c.loadFor('tok');
      expect(await c.save(5, '좋아요'), isFalse);
      expect(c.saveError, contains('010_reviews'));
      expect(c.saving, isFalse);
      c.dispose();
    });

    test('로그아웃하면 내 후기를 비운다', () async {
      final api = FakeApi();
      final c = ReviewsController(api: api, spotId: 1);
      await c.loadFor('tok');
      await c.save(4, '좋아요');
      await c.loadFor(null);
      expect(c.mine, isNull);
      c.dispose();
    });
  });

  group('화면', () {
    testWidgets('후기가 없으면 빈 상태 + 쓰기 폼, 별점 없이 남기면 안내', (tester) async {
      final api = FakeApi();
      await pumpDetail(tester, api);
      expect(find.text('여행자 후기'), findsOneWidget);
      expect(find.text('아직 후기가 없어요'), findsOneWidget);
      expect(find.text('후기 남기기'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '좋았어요');
      await tester.tap(find.text('남기기'));
      await tester.pumpAndSettle();
      expect(find.text('별점을 골라 주세요.'), findsOneWidget);
      expect(api.reviews, isEmpty);
    });

    testWidgets('별점과 글을 적어 남기면 목록에 나타나고 폼은 "고치기"로 바뀜', (tester) async {
      final api = FakeApi();
      await pumpDetail(tester, api);
      await tester.tap(find.byTooltip('4점'));
      await tester.enterText(find.byType(TextField), '오메기술이 맛있었어요');
      await tester.tap(find.text('남기기'));
      await tester.pumpAndSettle();
      expect(find.text('오메기술이 맛있었어요'), findsWidgets);
      expect(find.text('내 후기 고치기'), findsOneWidget);
      expect(find.text('지우기'), findsOneWidget);
      expect(find.text('1개'), findsOneWidget);
      expect(api.reviews.single.rating, 4);
    });

    testWidgets('로그인 전에는 로그인 안내만, 폼은 없음 · 목록은 보임', (tester) async {
      final api = FakeApi()..reviews.add(review(1, body: '다른 사람의 후기'));
      await pumpDetail(tester, api, auth: FakeChatAuth(token: null));
      expect(find.text('후기를 쓰려면 로그인해 주세요.'), findsOneWidget);
      expect(find.text('후기 남기기'), findsNothing);
      expect(find.text('다른 사람의 후기'), findsOneWidget);
      expect(find.text('평균 별점 5.0'), findsOneWidget);
    });

    testWidgets('후기 목록이 오지 않으면 오류 + 다시 시도, 상세는 살아 있음', (tester) async {
      final api = FakeApi()..failReviews = true;
      await pumpDetail(tester, api);
      expect(find.text('성산일출봉'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('다시 시도'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('다시 시도'), findsOneWidget);
    });

    testWidgets('후기가 10개를 넘으면 "후기 더 보기"', (tester) async {
      final api = FakeApi();
      for (var i = 1; i <= 12; i++) {
        api.reviews.add(review(i, body: '글 $i'));
      }
      await pumpDetail(tester, api, auth: FakeChatAuth(token: null));
      await tester.scrollUntilVisible(find.text('후기 더 보기'), 300, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text('후기 더 보기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('후기 더 보기'));
      await tester.pumpAndSettle();
      expect(find.text('후기 더 보기'), findsNothing);
      expect(find.text('글 1'), findsOneWidget);
    });
  });
}
