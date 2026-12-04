import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../auth/chat_auth.dart';
import '../models/chat.dart';

class ChatController extends ChangeNotifier {
  /// onConsentRequired: 서버가 403(동의 필요)으로 답하면 부릅니다. 동의가 철회·만료된 경우입니다.
  ChatController({
    required ApiClient api,
    required ChatAuth auth,
    this.onConsentRequired,
  }) : _api = api,
       _auth = auth;

  final VoidCallback? onConsentRequired;

  final ApiClient _api;
  final ChatAuth _auth;
  final List<ChatTurn> messages = [];
  bool loading = false;
  String? error;
  int freeRemaining = 3;
  bool requiresPersonalKey = false;

  void clear() {
    messages.clear();
    loading = false;
    error = null;
    freeRemaining = 3;
    requiresPersonalKey = false;
    notifyListeners();
  }

  Future<void> send(String content, {String? personalApiKey}) async {
    final question = content.trim();
    if (loading || question.isEmpty) return;
    await _ask(
      [
        ...messages,
        ChatTurn(role: 'user', content: question),
      ].take(10).toList(),
      personalApiKey: personalApiKey,
    );
  }

  Future<void> retry({String? personalApiKey}) async {
    if (!loading && messages.isNotEmpty && messages.last.role == 'user') {
      await _ask(messages.take(10).toList(), personalApiKey: personalApiKey);
    }
  }

  Future<void> _ask(List<ChatTurn> history, {String? personalApiKey}) async {
    final accessToken = _auth.accessToken;
    if (accessToken == null) {
      error = 'Google 로그인 후 상담을 이용해 주세요.';
      notifyListeners();
      return;
    }
    messages
      ..clear()
      ..addAll(history);
    loading = true;
    error = null;
    notifyListeners();

    try {
      final result = await _api.sendChatMessage(
        messages: history,
        accessToken: accessToken,
        personalApiKey: personalApiKey,
      );
      if (_auth.accessToken != accessToken) return;
      freeRemaining = result.freeRemaining;
      requiresPersonalKey = freeRemaining == 0;
      messages.add(ChatTurn(role: 'assistant', content: result.answer));
    } catch (e) {
      if (_auth.accessToken != accessToken) return;
      error = e is ApiException ? e.message : '답변을 가져오지 못했어요.';
      if (e is ApiException && e.statusCode == 402) {
        requiresPersonalKey = true;
      }
      if (e is ApiException && e.statusCode == 403) {
        onConsentRequired?.call();
      }
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}
