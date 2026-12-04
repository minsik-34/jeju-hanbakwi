import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../local.dart';
import 'safe_notifier.dart';

/// 술 · 특산품 찜(♡). 웹의 hooks/useLocalFavorites.ts 와 같은 일을 합니다.
/// 로그인하지 않았으면 서버를 부르지 않고, 누르면 화면을 먼저 바꾼 뒤 서버가 실패하면 되돌립니다.
class LocalFavoritesController extends ChangeNotifier with SafeNotifier {
  LocalFavoritesController({required ApiClient api}) : _api = api;

  final ApiClient _api;
  Set<String> keys = {};
  String? error;
  String? _token;

  bool get signedIn => _token != null;
  bool isFavorite(String type, String id) => keys.contains(favoriteKey(type, id));

  /// 로그인한 사람이 바뀌면(로그아웃 포함) 이전 사람의 찜을 지우고 다시 불러옵니다.
  Future<void> loadFor(String? accessToken) async {
    if (accessToken == _token) return;
    _token = accessToken;
    keys = {};
    error = null;
    notifyListeners();
    if (accessToken == null) return;
    try {
      final items = await _api.getLocalFavorites(accessToken);
      if (isDisposed || accessToken != _token) return;
      keys = {for (final f in items) favoriteKey(f.type, f.id)};
    } catch (e) {
      if (isDisposed || accessToken != _token) return;
      error = e is ApiException ? e.message : '찜 목록을 불러오지 못했어요.';
    }
    notifyListeners();
  }

  Future<void> toggle(String type, String id) async {
    final token = _token;
    if (token == null) return;
    final key = favoriteKey(type, id);
    final before = keys;
    final had = before.contains(key);
    keys = had ? ({...before}..remove(key)) : {...before, key};
    error = null;
    notifyListeners();
    try {
      if (had) {
        await _api.removeLocalFavorite(token, type, id);
      } else {
        await _api.addLocalFavorite(token, type, id);
      }
    } catch (e) {
      if (isDisposed || token != _token) return;
      keys = before;
      error = e is ApiException ? e.message : '찜을 바꾸지 못했어요.';
      notifyListeners();
    }
  }
}
