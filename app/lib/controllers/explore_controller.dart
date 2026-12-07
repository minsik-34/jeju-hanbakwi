import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/spot.dart';
import 'safe_notifier.dart';

/// 탐색 화면의 상태: 검색어 · 테마 + 서버에서 받은 관광지 목록.
/// 검색 · 거르기는 서버가 하고(조건이 바뀌면 처음부터 다시 받음), 목록은 첫 쪽만 받은 뒤
/// [loadMore] 로 커서를 따라 이어 받습니다. 지도는 조건에 맞는 곳을 모두 보여야 해서 [setMapMode] 로 전부 받습니다.
class ExploreController extends ChangeNotifier with SafeNotifier {
  ExploreController({required ApiClient api}) : _api = api;

  final ApiClient _api;

  String query = '';
  String theme = '';

  bool loading = true;
  String? error;

  /// 지금까지 받은 관광지(조건에 맞는 곳).
  List<Spot> visible = const [];

  /// 조건에 맞는 전체 개수(서버가 알려 줌).
  int total = 0;

  bool loadingMore = false;
  String? moreError;
  String? _next;
  bool _all = false;

  /// 요청 번호. 조건을 빠르게 바꿨을 때 늦게 도착한 옛 응답이 새 목록을 덮지 못하게 합니다.
  int _seq = 0;

  bool get hasMore => _next != null;

  Future<void> load() async {
    final mine = ++_seq;
    loading = true;
    error = null;
    moreError = null;
    loadingMore = false;
    notifyListeners();
    try {
      final page = _all
          ? await _api.getAllSpots(q: query, theme: theme)
          : await _api.getSpotPage(q: query, theme: theme);
      if (isDisposed || mine != _seq) return;
      visible = page.items;
      total = page.total;
      _next = page.nextCursor;
    } on ApiException catch (e) {
      if (isDisposed || mine != _seq) return;
      error = e.message;
      visible = const []; // 오류일 때 옛 결과를 그대로 두면 다른 조건의 목록이 이 조건의 것처럼 보입니다.
      total = 0;
      _next = null;
    }
    loading = false;
    notifyListeners();
  }

  /// 다음 쪽을 이어 붙입니다. 이미 받는 중이거나 끝이면 아무것도 하지 않습니다.
  Future<void> loadMore() async {
    final cursor = _next;
    if (cursor == null || loadingMore || loading) return;
    final mine = _seq;
    loadingMore = true;
    moreError = null;
    notifyListeners();
    try {
      final page = await _api.getSpotPage(q: query, theme: theme, cursor: cursor);
      if (isDisposed || mine != _seq) return;
      visible = [...visible, ...page.items];
      total = page.total;
      _next = page.nextCursor;
    } on ApiException catch (e) {
      if (isDisposed || mine != _seq) return;
      moreError = e.message;
    }
    loadingMore = false;
    notifyListeners();
  }

  Future<void> search(String text) {
    query = text.trim();
    return load();
  }

  /// 같은 테마를 다시 고르면 선택이 풀립니다(웹의 테마 칩과 같음).
  Future<void> toggleTheme(String value) {
    theme = theme == value ? '' : value;
    return load();
  }

  /// 홈 · 상세에서 "이 조건으로 찾아 줘" 하고 보낸 요청.
  Future<void> apply({String q = '', String theme = ''}) {
    query = q.trim();
    this.theme = theme;
    return load();
  }

  /// 지도 보기를 켜면 조건에 맞는 곳을 모두, 끄면 첫 쪽부터 다시 받습니다.
  Future<void> setMapMode(bool on) {
    if (_all == on) return Future.value();
    _all = on;
    return load();
  }
}
