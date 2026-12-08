import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/auth/chat_auth.dart';
import 'package:jeju_hanbakwi/models/chat.dart';
import 'package:jeju_hanbakwi/models/consent.dart';
import 'package:jeju_hanbakwi/models/local.dart';
import 'package:jeju_hanbakwi/models/plan.dart';
import 'package:jeju_hanbakwi/models/review.dart';
import 'package:jeju_hanbakwi/models/spot.dart';

/// 테스트에서 쓰는 관광지 JSON (docs/api.md 의 Spot 모양).
Map<String, dynamic> spotJson({
  int id = 1,
  String title = '성산일출봉',
  String oneLiner = '바다 위로 솟은 해돋이 명소',
  List<String> tags = const ['오름', '바다'],
  bool indoor = false,
  String? imageUrl,
  String? imageCredit,
}) => {
  'id': id,
  'title': title,
  'category': '관광지',
  'area': '동부',
  'address': '제주특별자치도 서귀포시 성산읍 일출로 284-12',
  'lat': 33.4581,
  'lng': 126.9426,
  'image_url': imageUrl,
  'image_credit': imageCredit,
  'image_source_url': null,
  'overview': '긴 소개 글',
  'one_liner': oneLiner,
  'theme_tags': tags,
  'indoor': indoor,
};

/// 웹 테스트(sample-spots.json)와 비슷한 세 곳: 바다 둘, 폭포 하나.
List<Spot> sampleSpots() => [
  Spot.fromJson(spotJson()),
  Spot.fromJson(
    spotJson(
      id: 2,
      title: '천지연폭포',
      oneLiner: '밤에도 걷기 좋은 폭포',
      tags: ['폭포', '사진'],
    ),
  ),
  Spot.fromJson(
    spotJson(
      id: 3,
      title: '협재해수욕장',
      oneLiner: '에메랄드빛 바다',
      tags: ['바다', '아이와'],
      indoor: false,
    ),
  ),
];

const notice = '학습용 샘플 자료예요. 술은 만 19세 이상만 마실 수 있어요.';

Map<String, dynamic> seasonJson({int month = 11}) => {
  'notice': notice,
  'month': month,
  'flowers': month == 4
      ? [
          {
            'id': 'canola',
            'name': '유채',
            'months': [3, 4],
            'story': '봄이면 밭을 노랗게 덮습니다.',
          },
        ]
      : <Map<String, dynamic>>[],
  'products': month == 7
      ? <Map<String, dynamic>>[]
      : [
          {
            'id': 'tangerine',
            'name': '노지 감귤',
            'kind': '과일',
            'area': '서귀포',
            'months': [10, 11, 12, 1],
            'note': '늦가을부터 겨울이 제철',
            'image_url': 'https://example.org/tangerine.jpg',
            'image_credit': 'Wikimedia Commons · CC0',
            'image_source_url':
                'https://commons.wikimedia.org/wiki/File:Tangerine.jpg',
          },
          {
            'id': 'blackpork',
            'name': '흑돼지',
            'kind': '축산물',
            'area': '제주 전역',
            'months': [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
            'note': '연중 먹을 수 있어요',
          },
        ],
};

Map<String, dynamic> planJson() => {
  'mode': 'rule',
  'answer': '바다와 숲을 둘러보는 일정이에요.',
  'itinerary': [
    {
      'day': 1,
      'date': '2026-12-03',
      'weather': null,
      'items': [
        {'time': '오전', 'spot_id': 1, 'title': '성산일출봉', 'reason': '바다 풍경을 즐겨요.'},
      ],
    },
  ],
  'sources': [spotJson()],
};

Map<String, dynamic> drinksJson() => {
  'notice': notice,
  'items': [
    {
      'id': 'gosori',
      'name': '고소리술',
      'kind': '증류식 소주',
      'strength': '40도 안팎',
      'story': '오메기술을 고소리에 내린 술',
      'taste': '맑고 진하다',
      'pairing': ['돔베고기', '방어회'],
    },
    {
      'id': 'citrus-wine',
      'name': '감귤 와인',
      'kind': '과실주',
      'strength': '12도 안팎',
      'story': '감귤즙을 발효한 술',
      'taste': '새콤하다',
      'pairing': ['치즈'],
    },
  ],
};

Map<String, dynamic> breweriesJson() => {
  'notice': notice,
  'drink': null,
  'items': [
    {
      'id': 'jeju-saemju',
      'name': '제주샘주',
      'area': '제주시',
      'town': '애월읍',
      'lat': 33.433,
      'lng': 126.357,
      'drinks': ['오메기술', '고소리술'],
      'note': '오메기술과 고소리술',
    },
    {
      'id': 'citrus',
      'name': '시트러스',
      'area': '서귀포시',
      'town': '남원읍',
      'lat': 33.283,
      'lng': 126.632,
      'drinks': ['감귤 와인'],
      'note': '',
    },
  ],
};

// 가짜 API 는 진짜 네트워크를 쓰지 않습니다. 혹시 불리면 바로 드러나도록 500 을 돌려줍니다.
final _noNetwork = MockClient((_) async => http.Response('', 500));

const offline = ApiException('서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.');

/// 서버 없이 화면을 시험하기 위한 가짜 ApiClient. fail* 을 켜면 그 주소만 "서버 꺼짐" 오류를 냅니다.
class FakeApi extends ApiClient {
  FakeApi({List<Spot>? spots})
    : spots = spots ?? sampleSpots(),
      super(baseUrl: 'http://fake', client: _noNetwork);

  List<Spot> spots;
  bool failSpots = false;
  bool failSeason = false;
  bool failDrinks = false;
  bool failProducts = false;
  bool failBreweries = false;
  bool failGift = false;
  bool failFavorites = false;
  // 저장한 상담 기록. 서버처럼 최근 것이 앞에 옵니다.
  final List<ChatLog> chatLogs = [];
  bool failChatLogs = false;
  ApiException? saveChatError;
  // 찜한 것('type:id'). 테스트가 미리 넣어 두거나 add · remove 결과를 확인합니다.
  final Set<String> favorites = {};
  String? lastFavoriteToken;
  Map<String, Object> lastGift = const {};
  bool failPlan = false;
  List<String> lastInclude = const [];
  List<int> lastSpotIds = const [];
  bool failChat = false;

  int spotsCalls = 0;
  int chatCalls = 0;
  final List<int> seasonMonths = [];
  List<ChatTurn> lastChatMessages = [];

  // 개인정보 동의. 기본은 이미 동의한 사용자(기존 상담 테스트용).
  bool consentAgreed = true;
  bool failConsent = false;
  int agreeCalls = 0;
  int withdrawCalls = 0;

  /// 서버처럼 거르고(q · theme, 대소문자 무시) 커서(여기서는 건너뛸 개수)로 이어 줍니다.
  @override
  Future<SpotPage> getSpotPage({String q = '', String theme = '', String? cursor, int limit = 20}) async {
    spotsCalls++;
    if (failSpots) throw offline;
    final word = q.trim().toLowerCase();
    final found = spots.where((s) {
      if (word.isNotEmpty && !'${s.title} ${s.oneLiner}'.toLowerCase().contains(word)) return false;
      if (theme.isNotEmpty && !s.themeTags.contains(theme)) return false;
      return true;
    }).toList();
    final start = cursor == null ? 0 : int.parse(cursor);
    final items = found.skip(start).take(limit).toList();
    final end = start + items.length;
    return SpotPage(items: items, total: found.length, nextCursor: end < found.length ? '$end' : null);
  }

  @override
  Future<Spot?> getSpot(int id) async {
    if (failSpots) throw offline;
    for (final s in spots) {
      if (s.id == id) return s;
    }
    return null;
  }

  @override
  Future<PlanResult> createPlan({
    required String message,
    required int days,
    String? companions,
    DateTime? startDate,
    List<String> include = const [],
    List<int> spotIds = const [],
  }) async {
    lastInclude = include;
    lastSpotIds = spotIds;
    if (failPlan) throw offline;
    return PlanResult.fromJson(planJson());
  }

  @override
  Future<ChatResult> sendChatMessage({
    required List<ChatTurn> messages,
    required String accessToken,
    String? personalApiKey,
  }) async {
    chatCalls++;
    lastChatMessages = messages;
    if (failChat) throw offline;
    return const ChatResult(
      answer: '오메기술은 빙떡과 잘 어울려요.',
      freeRemaining: 2,
      usedPersonalKey: false,
    );
  }

  @override
  Future<ConsentStatus> getConsent(String accessToken) async {
    if (failConsent) throw offline;
    return ConsentStatus(version: '2026-12-04', agreed: consentAgreed);
  }

  @override
  Future<ConsentStatus> agreeConsent(String accessToken, String version) async {
    agreeCalls++;
    consentAgreed = true;
    return ConsentStatus(version: version, agreed: true);
  }

  @override
  Future<void> withdrawConsent(String accessToken) async {
    withdrawCalls++;
    consentAgreed = false;
    chatLogs.clear(); // 서버도 철회하면 저장한 기록을 모두 지웁니다.
  }

  @override
  Future<Season> getSeason(int month) async {
    seasonMonths.add(month);
    if (failSeason) throw offline;
    return Season.fromJson(seasonJson(month: month));
  }

  @override
  Future<ProductList> getProducts() async {
    if (failProducts) throw offline;
    return ProductList.fromJson({
      'notice': notice,
      'month': null,
      'items': [
        ...(seasonJson(month: 11)['products'] as List),
        {'id': 'hallabong', 'name': '한라봉', 'kind': '과일', 'area': '서귀포', 'months': [12, 1, 2, 3], 'note': ''},
      ],
    });
  }

  @override
  Future<DrinkList> getDrinks() async {
    if (failDrinks) throw offline;
    return DrinkList.fromJson(drinksJson());
  }

  @override
  Future<BreweryList> getBreweries() async {
    if (failBreweries) throw offline;
    return BreweryList.fromJson(breweriesJson());
  }

  @override
  Future<List<ChatLogSummary>> getChatLogs(String accessToken) async {
    if (failChatLogs) throw offline;
    return [for (final log in chatLogs) ChatLogSummary(id: log.id, title: log.title, createdAt: log.createdAt)];
  }

  @override
  Future<ChatLog> getChatLog(String accessToken, int id) async {
    if (failChatLogs) throw offline;
    return chatLogs.firstWhere((log) => log.id == id, orElse: () => throw const ApiException('기록을 찾을 수 없어요.', statusCode: 404));
  }

  @override
  Future<ChatLogSummary> saveChatLog(String accessToken, List<ChatTurn> messages) async {
    if (saveChatError case final error?) throw error;
    final log = ChatLog(
      id: chatLogs.length + 1,
      title: messages.first.content,
      createdAt: '2026-12-04T04:40:17Z',
      messages: List.of(messages),
    );
    chatLogs.insert(0, log);
    return ChatLogSummary(id: log.id, title: log.title, createdAt: log.createdAt);
  }

  @override
  Future<void> deleteChatLog(String accessToken, int id) async {
    if (failChatLogs) throw offline;
    chatLogs.removeWhere((log) => log.id == id);
  }

  // ---- 저장한 일정: 로그인한 한 사람의 일정(앞이 최근) ----
  final List<SavedTrip> trips = [];
  bool failTrips = false;
  String? lastTripTitle;

  @override
  Future<List<SavedTrip>> getTrips(String accessToken) async {
    if (failTrips) throw offline;
    return List.of(trips);
  }

  @override
  Future<SavedTrip> saveTrip(String accessToken, String title, List<PlanDay> itinerary) async {
    if (failTrips) throw offline;
    lastTripTitle = title;
    final trip = SavedTrip(id: trips.length + 1, title: title, itinerary: itinerary, createdAt: '2026-12-07T08:00:00Z');
    trips.insert(0, trip);
    return trip;
  }

  @override
  Future<void> deleteTrip(String accessToken, int id) async {
    if (failTrips) throw offline;
    trips.removeWhere((trip) => trip.id == id);
  }

  // ---- 회원 탈퇴 ----
  int deleteAccountCalls = 0;
  bool failDeleteAccount = false;

  @override
  Future<void> deleteAccount(String accessToken) async {
    if (failDeleteAccount) throw offline;
    deleteAccountCalls++;
    trips.clear();
    spotFavorites.clear();
    chatLogs.clear();
    consentAgreed = false;
  }

  // ---- 관광지 찜: 로그인한 한 사람의 찜 번호 ----
  final Set<int> spotFavorites = {};
  bool failSpotFavorites = false;

  @override
  Future<List<Spot>> getSpotFavorites(String accessToken) async {
    if (failSpotFavorites) throw offline;
    return [for (final id in spotFavorites) (await getSpot(id))!];
  }

  @override
  Future<void> addSpotFavorite(String accessToken, int spotId) async {
    if (failSpotFavorites) throw offline;
    spotFavorites.add(spotId);
  }

  @override
  Future<void> removeSpotFavorite(String accessToken, int spotId) async {
    if (failSpotFavorites) throw offline;
    spotFavorites.remove(spotId);
  }

  @override
  Future<List<LocalFavorite>> getLocalFavorites(String accessToken) async {
    lastFavoriteToken = accessToken;
    if (failFavorites) throw offline;
    return [
      for (final key in favorites) LocalFavorite(type: key.split(':').first, id: key.split(':').last, name: ''),
    ];
  }

  @override
  Future<void> addLocalFavorite(String accessToken, String type, String id) async {
    if (failFavorites) throw offline;
    favorites.add('$type:$id');
  }

  @override
  Future<void> removeLocalFavorite(String accessToken, String type, String id) async {
    if (failFavorites) throw offline;
    favorites.remove('$type:$id');
  }

  // ---- 후기: 서버처럼 최신(번호 큰 것)이 먼저, 한 사람 한 개(여기서는 로그인한 한 사람) ----
  final List<MyReview> reviews = []; // 모두의 후기. 마지막에 있는 것이 가장 최근
  int? myReviewId; // 로그인한 사람의 후기 번호
  bool failReviews = false;
  ApiException? saveReviewError;
  int reviewListCalls = 0;

  MyReview _fakeReview(int id, int rating, String body) =>
      MyReview(id: id, author: '제주 여행자 0001', rating: rating, body: body, createdAt: '2026-12-0${id % 9}T00:00:00+00:00');

  @override
  Future<ReviewPage> getReviews(int spotId, {String? cursor}) async {
    reviewListCalls++;
    if (failReviews) throw offline;
    final shown = reviews.reversed.where((r) => !r.hidden).toList();
    final start = cursor == null ? 0 : int.parse(cursor);
    final items = shown.skip(start).take(10).toList();
    final end = start + items.length;
    final average = shown.isEmpty ? null : shown.fold<int>(0, (s, r) => s + r.rating) / shown.length;
    return ReviewPage(items: items, total: shown.length, average: average, nextCursor: end < shown.length ? '$end' : null);
  }

  @override
  Future<MyReview?> getMyReview(String accessToken, int spotId) async {
    if (failReviews) throw offline;
    for (final r in reviews) {
      if (r.id == myReviewId) return r;
    }
    return null;
  }

  @override
  Future<MyReview> saveReview(String accessToken, int spotId, int rating, String body) async {
    if (saveReviewError case final error?) throw error;
    reviews.removeWhere((r) => r.id == myReviewId);
    final review = _fakeReview(reviews.length + 100, rating, body);
    myReviewId = review.id;
    reviews.add(review);
    return review;
  }

  @override
  Future<void> deleteReview(String accessToken, int spotId) async {
    reviews.removeWhere((r) => r.id == myReviewId);
    myReviewId = null;
  }

  @override
  Future<GiftList> getGift({
    required String budget,
    required String recipient,
    required bool drink,
    required int month,
  }) async {
    lastGift = {'budget': budget, 'recipient': recipient, 'drink': drink, 'month': month};
    if (failGift) throw offline;
    return GiftList.fromJson(giftJson(drink: drink));
  }
}

class FakeChatAuth extends ChatAuth {
  FakeChatAuth({this.configured = true, this.token = 'test-user-token'});

  @override
  final bool configured;
  String? token;

  @override
  @override
  bool get busy => false;

  @override
  String? get accessToken => token;

  @override
  String? get error => null;

  @override
  Future<void> signInWithGoogle() async {
    token = 'test-user-token';
    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    token = null;
    notifyListeners();
  }
}

/// 전통주가 많은 API. 양조장 부분이 화면 아래 멀리 있을 때를 시험합니다(실제 서버는 6가지).
class ManyDrinksApi extends FakeApi {
  @override
  Future<DrinkList> getDrinks() async {
    final base = drinksJson();
    final items = [
      for (var i = 0; i < 8; i++)
        {
          ...(base['items'] as List).first as Map<String, dynamic>,
          'id': 'd$i',
          'name': i == 0 ? '감귤 와인' : '술 $i',
        },
    ];
    return DrinkList.fromJson({'notice': notice, 'items': items});
  }
}

/// 제철 응답이 오는 시점을 테스트가 정하는 API. 달을 빠르게 바꿨을 때를 시험합니다.
class GatedSeasonApi extends FakeApi {
  final pending = <({int month, Completer<Season> done})>[];

  @override
  Future<Season> getSeason(int month) {
    final done = Completer<Season>();
    pending.add((month: month, done: done));
    return done.future;
  }
}

Map<String, dynamic> giftJson({bool drink = false}) => {
  'notice': notice,
  'month': 12,
  'note': '가격은 자료에 없어 예산은 고르는 개수(1~3개)로만 맞췄어요.',
  'items': [
    if (drink) {'type': 'drink', 'id': 'omegi', 'name': '오메기술', 'kind': '맑은 술(약주)', 'reason': '만 19세 이상에게만 선물하세요.'},
    {'type': 'product', 'id': 'hallabong', 'name': '한라봉', 'kind': '과일', 'reason': '12월 제철 과일이에요.'},
  ],
};
