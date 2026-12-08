// 서버와 통하는 유일한 문: 화면과 컨트롤러는 http 를 직접 부르지 않고 여기 메서드만 씁니다.
// 주소와 응답 모양은 docs/api.md 와 같고, 웹의 web/src/lib/api.ts 와 같은 주소를 부릅니다.
// 새 서버 주소를 쓰려면 docs/api.md 를 먼저 고치고 이 파일에 메서드를 하나 더하세요.

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/chat.dart';
import '../models/consent.dart';
import '../models/local.dart';
import '../models/plan.dart';
import '../models/review.dart';
import '../models/spot.dart';

/// 서버가 돌려준 오류(또는 서버에 닿지 못한 상황)를 한국어 메시지로 담습니다.
class ApiException implements Exception {
  final String message;
  final int? statusCode; // 서버에 닿지 못했으면 null

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// 서버(FastAPI)와 통하는 **유일한 문**.
/// 서버 오류는 모두 한국어 메시지를 담은 [ApiException] 으로 바뀌어 나옵니다.
/// [client] 를 밖에서 넣을 수 있게 해 두면 테스트에서 가짜 서버를 꽂을 수 있습니다.
class ApiClient {
  final http.Client _client;
  final String baseUrl;

  ApiClient({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? Config.apiUrl;

  // ---- 관광지 ----

  /// 관광지 한 쪽. 검색 · 테마 거르기는 서버가 하고, [cursor] 로 이어 받습니다(커서 방식, docs/api.md).
  Future<SpotPage> getSpotPage({
    String q = '',
    String theme = '',
    String? cursor,
    int limit = 20,
  }) async {
    final json =
        await _get(
              '/spots',
              query: {
                if (q.isNotEmpty) 'q': q,
                if (theme.isNotEmpty) 'theme': theme,
                if (cursor != null) 'cursor': cursor,
                'limit': '$limit',
              },
            )
            as Map<String, dynamic>;
    return SpotPage(
      items: (json['items'] as List)
          .map((e) => Spot.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: json['total'] as int,
      nextCursor: json['next_cursor'] as String?,
    );
  }

  /// 조건에 맞는 곳을 모두 이어 받습니다(지도처럼 한꺼번에 보여야 할 때). 커서를 끝까지 따라갑니다.
  Future<SpotPage> getAllSpots({String q = '', String theme = ''}) async {
    final first = await getSpotPage(q: q, theme: theme, limit: 50);
    final items = [...first.items];
    var cursor = first.nextCursor;
    while (cursor != null) {
      final next = await getSpotPage(q: q, theme: theme, cursor: cursor, limit: 50);
      items.addAll(next.items);
      cursor = next.nextCursor;
    }
    return SpotPage(items: items, total: first.total, nextCursor: null);
  }

  Future<PlanResult> createPlan({
    required String message,
    required int days,
    String? companions,
    DateTime? startDate,
    List<String> include = const [],
    List<int> spotIds = const [],
  }) async {
    final body = <String, dynamic>{'message': message, 'days': days};
    // 비어 있지 않으면 서버가 이 관광지들 안에서만 일정을 짭니다(찜한 곳으로 일정 짜기).
    if (spotIds.isNotEmpty) body['spot_ids'] = spotIds;
    // 'brewery' = 양조장 들르기, 'season' = 제철 특산품 맛보기
    if (include.isNotEmpty) body['include'] = include;
    if (companions != null && companions.isNotEmpty) {
      body['companions'] = companions;
    }
    if (startDate != null) {
      body['start_date'] = startDate.toIso8601String().substring(0, 10);
    }
    final response =
        await _postJson('/agent/plan', body) as Map<String, dynamic>;
    return PlanResult.fromJson(response);
  }

  Future<ChatResult> sendChatMessage({
    required List<ChatTurn> messages,
    required String accessToken,
    String? personalApiKey,
  }) async {
    final response =
        await _postJson(
              '/agent/chat',
              {
                'messages': messages
                    .map((message) => message.toJson())
                    .toList(),
              },
              headers: {
                'Authorization': 'Bearer $accessToken',
                if (personalApiKey != null && personalApiKey.isNotEmpty)
                  'X-Gemini-Api-Key': personalApiKey,
              },
            )
            as Map<String, dynamic>;
    return ChatResult.fromJson(response);
  }

  // ---- 개인정보 동의 (로그인 필요) ----

  Future<ConsentStatus> getConsent(String accessToken) async =>
      ConsentStatus.fromJson(
        await _get('/me/consent', headers: _bearer(accessToken))
            as Map<String, dynamic>,
      );

  /// 필수 두 항목을 화면에서 모두 체크했을 때만 부릅니다. 서버도 true 만 받습니다.
  Future<ConsentStatus> agreeConsent(
    String accessToken,
    String version,
  ) async => ConsentStatus.fromJson(
    await _postJson('/me/consent', {
          'version': version,
          'agree_privacy': true,
          'over_14': true,
        }, headers: _bearer(accessToken))
        as Map<String, dynamic>,
  );

  /// 동의 철회. 서버는 본문 없는 204 로 답합니다.
  Future<void> withdrawConsent(String accessToken) async {
    final http.Response response;
    try {
      response = await _client
          .delete(
            Uri.parse('$baseUrl/me/consent'),
            headers: _bearer(accessToken),
          )
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const ApiException('서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        _detailOf(utf8.decode(response.bodyBytes), response.statusCode),
        statusCode: response.statusCode,
      );
    }
  }

  // ---- 저장한 상담 기록 (로그인 필요, 저장은 "대화 저장"을 누를 때만) ----

  Future<List<ChatLogSummary>> getChatLogs(String accessToken) async {
    final json = await _get('/me/chats', headers: _bearer(accessToken)) as List;
    return json.map((e) => ChatLogSummary.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ChatLog> getChatLog(String accessToken, int id) async =>
      ChatLog.fromJson(await _get('/me/chats/$id', headers: _bearer(accessToken)) as Map<String, dynamic>);

  /// 동의하지 않았으면 403, 이미 50개면 409 — 서버 안내 문구가 ApiException 으로 옵니다.
  Future<ChatLogSummary> saveChatLog(String accessToken, List<ChatTurn> messages) async => ChatLogSummary.fromJson(
    await _postJson('/me/chats', {
          'messages': messages.map((m) => m.toJson()).toList(),
        }, headers: _bearer(accessToken))
        as Map<String, dynamic>,
  );

  Future<void> deleteChatLog(String accessToken, int id) => _delete('/me/chats/$id', headers: _bearer(accessToken));

  // ---- 저장한 일정 (로그인 필요) ----
  Future<List<SavedTrip>> getTrips(String accessToken) async {
    final json = await _get('/me/trips', headers: _bearer(accessToken)) as List;
    return json.map((e) => SavedTrip.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// 50개를 넘으면 409, 저장할 장소가 없으면 422 — 서버 안내 문구가 ApiException 으로 옵니다.
  Future<SavedTrip> saveTrip(String accessToken, String title, List<PlanDay> itinerary) async => SavedTrip.fromJson(
    await _postJson('/me/trips', {
          'title': title,
          'itinerary': [for (final day in itinerary) day.toJson()],
        }, headers: _bearer(accessToken))
        as Map<String, dynamic>,
  );

  Future<void> deleteTrip(String accessToken, int id) => _delete('/me/trips/$id', headers: _bearer(accessToken));

  /// 회원 탈퇴: 내 자료와 로그인 계정을 모두 지웁니다(204).
  Future<void> deleteAccount(String accessToken) => _delete('/me', headers: _bearer(accessToken));

  // ---- 술 · 특산품 찜 (로그인 필요) ----

  // ---- 관광지 찜 (로그인 필요) ----
  Future<List<Spot>> getSpotFavorites(String accessToken) async {
    final json = await _get('/me/favorites', headers: _bearer(accessToken)) as List;
    return json.map((e) => Spot.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> addSpotFavorite(String accessToken, int spotId) async {
    await _postJson('/me/favorites', {'spot_id': spotId}, headers: _bearer(accessToken));
  }

  Future<void> removeSpotFavorite(String accessToken, int spotId) =>
      _delete('/me/favorites/$spotId', headers: _bearer(accessToken));

  Future<List<LocalFavorite>> getLocalFavorites(String accessToken) async {
    final json = await _get('/me/local-favorites', headers: _bearer(accessToken)) as Map<String, dynamic>;
    return (json['items'] as List).map((e) => LocalFavorite.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// type: drink · product. 이미 찜했어도 서버는 201 로 답합니다.
  Future<void> addLocalFavorite(String accessToken, String type, String id) async {
    await _postJson('/me/local-favorites', {'type': type, 'id': id}, headers: _bearer(accessToken));
  }

  /// 찜하지 않았어도 서버는 204 로 답합니다.
  Future<void> removeLocalFavorite(String accessToken, String type, String id) =>
      _delete('/me/local-favorites/${Uri.encodeComponent(type)}/${Uri.encodeComponent(id)}', headers: _bearer(accessToken));

  // ---- 관광지 후기 ----

  Future<ReviewPage> getReviews(int spotId, {String? cursor}) async => ReviewPage.fromJson(
    await _get('/spots/$spotId/reviews', query: {'limit': '10', if (cursor != null) 'cursor': cursor}) as Map<String, dynamic>,
  );

  /// 아직 안 썼으면(404) 오류가 아니라 null.
  Future<MyReview?> getMyReview(String accessToken, int spotId) async {
    try {
      return MyReview.fromJson(await _get('/me/reviews/$spotId', headers: _bearer(accessToken)) as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  /// 쓰기와 고치기를 같은 주소로 합니다(관광지당 한 사람 한 개).
  Future<MyReview> saveReview(String accessToken, int spotId, int rating, String body) async => MyReview.fromJson(
    await _putJson('/me/reviews/$spotId', {'rating': rating, 'body': body}, headers: _bearer(accessToken)) as Map<String, dynamic>,
  );

  Future<void> deleteReview(String accessToken, int spotId) => _delete('/me/reviews/$spotId', headers: _bearer(accessToken));

  Map<String, String> _bearer(String accessToken) => {
    'Authorization': 'Bearer $accessToken',
  };

  /// 관광지 한 곳. 없는 번호(404)는 오류가 아니라 null — 화면은 "찾을 수 없어요"를 보여 줍니다.
  Future<Spot?> getSpot(int id) async {
    try {
      return Spot.fromJson(await _get('/spots/$id') as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 422) return null;
      rethrow;
    }
  }

  // ---- 내 주제: 제주 술 · 특산품 ----

  Future<Season> getSeason(int month) async => Season.fromJson(
    await _get('/local/season', query: {'month': '$month'})
        as Map<String, dynamic>,
  );

  Future<ProductList> getProducts() async =>
      ProductList.fromJson(await _get('/local/products') as Map<String, dynamic>);

  Future<DrinkList> getDrinks() async =>
      DrinkList.fromJson(await _get('/local/drinks') as Map<String, dynamic>);

  Future<BreweryList> getBreweries() async => BreweryList.fromJson(
    await _get('/local/breweries') as Map<String, dynamic>,
  );

  /// 선물 고르기. budget: small · mid · big, recipient: 부모님 · 친구 · 동료 · 아이
  Future<GiftList> getGift({
    required String budget,
    required String recipient,
    required bool drink,
    required int month,
  }) async => GiftList.fromJson(
    await _get(
          '/local/gift',
          query: {
            'budget': budget,
            'recipient': recipient,
            'drink': '$drink',
            'month': '$month',
          },
        )
        as Map<String, dynamic>,
  );

  // ---- 공통 처리 ----

  Future<dynamic> _get(
    String path, {
    Map<String, String>? query,
    Map<String, String> headers = const {},
  }) async {
    final uri = Uri.parse(
      '$baseUrl$path',
    ).replace(queryParameters: (query == null || query.isEmpty) ? null : query);

    final http.Response response;
    try {
      response = await _client
          .get(uri, headers: {'Accept': 'application/json', ...headers})
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      // 서버가 꺼져 있거나 주소가 틀린 경우. 앱이 죽지 않고 안내 문구를 보여 주게 합니다.
      throw const ApiException('서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.');
    }

    // 한글이 깨지지 않도록 바이트를 직접 UTF-8 로 풉니다.
    final text = utf8.decode(response.bodyBytes);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(text);
    }
    throw ApiException(
      _detailOf(text, response.statusCode),
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> _postJson(
    String path,
    Map<String, dynamic> body, {
    Map<String, String> headers = const {},
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              ...headers,
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 45));
    } catch (_) {
      throw const ApiException('서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.');
    }

    final text = utf8.decode(response.bodyBytes);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(text);
    }
    throw ApiException(
      _detailOf(text, response.statusCode),
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> _putJson(
    String path,
    Map<String, dynamic> body, {
    Map<String, String> headers = const {},
  }) async {
    final http.Response response;
    try {
      response = await _client
          .put(
            Uri.parse('$baseUrl$path'),
            headers: {'Accept': 'application/json', 'Content-Type': 'application/json', ...headers},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const ApiException('서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.');
    }
    final text = utf8.decode(response.bodyBytes);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(text);
    }
    throw ApiException(_detailOf(text, response.statusCode), statusCode: response.statusCode);
  }

  /// 본문 없는 204 로 답하는 지우기 주소용.
  Future<void> _delete(String path, {Map<String, String> headers = const {}}) async {
    final http.Response response;
    try {
      response = await _client.delete(Uri.parse('$baseUrl$path'), headers: headers).timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const ApiException('서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(_detailOf(utf8.decode(response.bodyBytes), response.statusCode), statusCode: response.statusCode);
    }
  }

  /// 오류 본문 `{detail: "..."}` 에서 설명을 꺼냅니다.
  /// detail 이 글자가 아니면(입력 검사 오류 목록 등) 웹과 같은 일반 안내를 씁니다.
  String _detailOf(String text, int status) {
    try {
      final json = jsonDecode(text);
      if (json is Map && json['detail'] is String) {
        return json['detail'] as String;
      }
    } catch (_) {}
    return '서버 오류가 났어요. ($status)';
  }

  void close() => _client.close();
}
