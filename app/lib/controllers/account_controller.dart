import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import 'safe_notifier.dart';

/// 회원 탈퇴. 웹의 hooks/useDeleteAccount.ts 와 같은 일을 합니다.
/// 서버에서 내 자료와 계정을 지운 뒤 이 기기의 로그인도 지웁니다.
/// error 는 한국어 글이고 화면이 context.tx 로 번역합니다.
class AccountController extends ChangeNotifier with SafeNotifier {
  AccountController({required ApiClient api}) : _api = api;

  final ApiClient _api;
  bool busy = false;
  String? error;

  /// 탈퇴를 마쳤으면 true.
  Future<bool> remove(String? accessToken, Future<void> Function() signOut) async {
    if (accessToken == null || busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _api.deleteAccount(accessToken);
    } catch (e) {
      error = e is ApiException ? e.message : '탈퇴를 마치지 못했어요. 잠시 뒤에 다시 시도해 주세요.';
      busy = false;
      notifyListeners();
      return false;
    }
    busy = false;
    notifyListeners();
    // 계정이 이미 지워져 서버 로그아웃이 실패해도, 이 기기에 남은 로그인은 지워야 합니다.
    try {
      await signOut();
    } catch (_) {}
    return true;
  }
}
