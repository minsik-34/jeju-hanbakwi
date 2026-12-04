import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/chat.dart';
import 'safe_notifier.dart';

/// 저장한 상담 기록: 목록 · 저장 · 열어 보기 · 지우기. 웹의 hooks/useChatLogs.ts 와 같은 일을 합니다.
/// 화면이 동의한 로그인 사용자의 토큰을 loadFor 로 넘기고, null 이면(로그아웃 · 동의 철회) 모두 비웁니다.
class ChatLogsController extends ChangeNotifier with SafeNotifier {
  /// onConsentRequired: 저장할 때 서버가 403(동의 필요)으로 답하면 부릅니다.
  ChatLogsController({required ApiClient api, this.onConsentRequired}) : _api = api;

  final ApiClient _api;
  final VoidCallback? onConsentRequired;
  String? _token;

  List<ChatLogSummary> logs = [];
  bool loading = false;
  String? listError;
  ChatLog? opened;
  bool busy = false;
  String? notice;
  String? error;

  Future<void> loadFor(String? accessToken) async {
    if (accessToken == _token) return;
    _token = accessToken;
    logs = [];
    opened = null;
    notice = null;
    error = null;
    listError = null;
    notifyListeners();
    await reload();
  }

  Future<void> reload() async {
    final token = _token;
    if (token == null) return;
    loading = true;
    listError = null;
    notifyListeners();
    try {
      final result = await _api.getChatLogs(token);
      if (isDisposed || token != _token) return;
      logs = result;
    } catch (e) {
      if (isDisposed || token != _token) return;
      listError = e is ApiException ? e.message : '기록을 불러오지 못했어요.';
    }
    loading = false;
    notifyListeners();
  }

  // 서버 일은 한 번에 하나씩: 바쁜 표시 · 오류 처리를 한 곳에서
  Future<void> _run(Future<void> Function(String token) work, String failMessage) async {
    final token = _token;
    if (token == null || busy) return;
    busy = true;
    notice = null;
    error = null;
    notifyListeners();
    try {
      await work(token);
    } catch (e) {
      if (isDisposed || token != _token) return;
      error = e is ApiException ? e.message : failMessage;
      if (e is ApiException && e.statusCode == 403) onConsentRequired?.call();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> save(List<ChatTurn> messages) => _run((token) async {
    await _api.saveChatLog(token, messages);
    notice = '대화를 저장했어요.';
    await reload();
  }, '대화를 저장하지 못했어요.');

  Future<void> open(int id) => _run((token) async {
    opened = await _api.getChatLog(token, id);
  }, '기록을 열지 못했어요.');

  Future<void> remove(int id) => _run((token) async {
    await _api.deleteChatLog(token, id);
    if (opened?.id == id) opened = null;
    notice = '기록을 지웠어요.';
    await reload();
  }, '기록을 지우지 못했어요.');

  void close() {
    opened = null;
    notifyListeners();
  }
}
