import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/spot.dart';
import 'safe_notifier.dart';

/// 관광지 찜(♡). 웹의 hooks/useSpotFavorites.ts 와 같은 일을 합니다.
/// 로그인하지 않았으면 서버를 부르지 않고, 누르면 화면을 먼저 바꾼 뒤 서버가 실패하면 되돌립니다.
class SpotFavoritesController extends ChangeNotifier with SafeNotifier {
  SpotFavoritesController({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// 서버가 준 찜 목록(최근 순). 이 화면에서 뺀 것은 [ids] 로 걸러 [spots] 에 보여 줍니다.
  List<Spot> _loaded = [];
  Set<int> ids = {};
  bool loading = false;
  String? error;
  String? _token;

  bool get signedIn => _token != null;
  bool isFavorite(int spotId) => ids.contains(spotId);
  List<Spot> get spots => [for (final s in _loaded) if (ids.contains(s.id)) s];

  /// 로그인한 사람이 바뀌면(로그아웃 포함) 이전 사람의 찜을 지우고 다시 불러옵니다.
  Future<void> loadFor(String? accessToken) async {
    if (accessToken == _token && !(accessToken != null && error != null)) return;
    _token = accessToken;
    _loaded = [];
    ids = {};
    error = null;
    loading = accessToken != null;
    notifyListeners();
    if (accessToken == null) return;
    try {
      final items = await _api.getSpotFavorites(accessToken);
      if (isDisposed || accessToken != _token) return;
      _loaded = items;
      ids = {for (final s in items) s.id};
    } catch (e) {
      if (isDisposed || accessToken != _token) return;
      error = e is ApiException ? e.message : '찜 목록을 불러오지 못했어요.';
    }
    loading = false;
    notifyListeners();
  }

  /// 오류 뒤 "다시 시도".
  Future<void> reload() {
    final token = _token;
    _token = null;
    return loadFor(token);
  }

  Future<void> toggle(int spotId) async {
    final token = _token;
    if (token == null) return;
    final before = ids;
    final had = before.contains(spotId);
    ids = had ? ({...before}..remove(spotId)) : {...before, spotId};
    error = null;
    notifyListeners();
    try {
      if (had) {
        await _api.removeSpotFavorite(token, spotId);
      } else {
        await _api.addSpotFavorite(token, spotId);
      }
    } catch (e) {
      if (isDisposed || token != _token) return;
      ids = before;
      error = e is ApiException ? e.message : '찜을 바꾸지 못했어요.';
      notifyListeners();
    }
  }
}
