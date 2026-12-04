import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/consent.dart';

/// 로그인한 사용자의 개인정보 동의 상태와, 동의서 체크 상태를 들고 있습니다.
/// 화면은 이 컨트롤러만 보고, 서버는 api_client 를 거쳐서만 부릅니다.
class ConsentController extends ChangeNotifier {
  ConsentController({required ApiClient api}) : _api = api;

  final ApiClient _api;
  ConsentStatus? status;
  bool loading = false;
  bool saving = false;
  String? error;
  bool privacyChecked = false;
  bool over14Checked = false;
  String? _token;

  /// 필수 두 항목을 모두 체크해야 동의 버튼이 켜집니다.
  bool get canAgree => privacyChecked && over14Checked;

  void setPrivacy(bool value) {
    privacyChecked = value;
    notifyListeners();
  }

  void setOver14(bool value) {
    over14Checked = value;
    notifyListeners();
  }

  /// "모두 동의" — 하나라도 빠졌으면 모두 켜고, 모두 켜져 있으면 모두 끕니다.
  void toggleAll() {
    final next = !canAgree;
    privacyChecked = next;
    over14Checked = next;
    notifyListeners();
  }

  /// 로그인한 사람이 바뀌면(로그아웃 포함) 이전 사람의 상태를 지우고 다시 묻습니다.
  Future<void> loadFor(String? accessToken) async {
    if (accessToken == _token && (status != null || loading)) return;
    _token = accessToken;
    status = null;
    error = null;
    privacyChecked = false;
    over14Checked = false;
    if (accessToken == null) {
      notifyListeners();
      return;
    }
    await reload();
  }

  Future<void> reload() async {
    final token = _token;
    if (token == null) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await _api.getConsent(token);
      if (token != _token) return;
      status = result;
    } catch (e) {
      if (token != _token) return;
      error = e is ApiException ? e.message : '동의 상태를 확인하지 못했어요.';
    } finally {
      if (token == _token) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> agree() async {
    final token = _token;
    final current = status;
    if (token == null || current == null || !canAgree || saving) return;
    saving = true;
    error = null;
    notifyListeners();
    try {
      status = await _api.agreeConsent(token, current.version);
    } catch (e) {
      error = e is ApiException ? e.message : '동의를 저장하지 못했어요.';
      // 409 = 동의서가 바뀜. 새 버전을 다시 불러와 보여 줍니다.
      if (e is ApiException && e.statusCode == 409) {
        saving = false;
        await reload();
        return;
      }
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> withdraw() async {
    final token = _token;
    final current = status;
    if (token == null || current == null || saving) return;
    saving = true;
    error = null;
    notifyListeners();
    try {
      await _api.withdrawConsent(token);
      status = ConsentStatus(version: current.version, agreed: false);
      privacyChecked = false;
      over14Checked = false;
    } catch (e) {
      error = e is ApiException ? e.message : '동의를 철회하지 못했어요.';
    } finally {
      saving = false;
      notifyListeners();
    }
  }
}
