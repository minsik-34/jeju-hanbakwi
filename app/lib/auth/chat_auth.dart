import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class ChatAuth extends ChangeNotifier {
  bool get configured;
  bool get busy;
  String? get accessToken;
  String? get error;

  Future<void> signInWithGoogle();
  Future<void> signOut();
}

String formatGoogleSignInError(String message) {
  final normalized = message.toLowerCase();
  if (normalized.contains('provider is not enabled') ||
      normalized.contains('unsupported provider') ||
      normalized.contains('validation_failed')) {
    return 'Supabase에서 Google 로그인을 사용할 수 없어요. Supabase Authentication의 Google 공급자 설정을 확인해 주세요.';
  }

  return message;
}

class SupabaseChatAuth extends ChatAuth {
  SupabaseChatAuth(this._client) {
    _session = _client?.auth.currentSession;
    _subscription = _client?.auth.onAuthStateChange.listen((state) {
      _session = state.session;
      notifyListeners();
    });
  }

  static const _appRedirect = 'com.goldmagnet.jejuhanbakwi://login-callback';

  final SupabaseClient? _client;
  Session? _session;
  StreamSubscription<AuthState>? _subscription;
  bool _busy = false;
  String? _error;

  @override
  bool get configured => _client != null;

  @override
  bool get busy => _busy;

  @override
  String? get accessToken => _session?.accessToken;

  @override
  String? get error => _error;

  @override
  Future<void> signInWithGoogle() async {
    final client = _client;
    if (client == null || _busy) return;
    _setBusy(true);
    try {
      final started = await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? '${Uri.base.origin}/chat' : _appRedirect,
      );
      if (!started) _error = 'Google 로그인 화면을 열지 못했어요.';
    } on AuthException catch (error) {
      _error = formatGoogleSignInError(error.message);
    } on Exception {
      _error = 'Google 로그인에 연결할 수 없어요. 잠시 뒤 다시 시도해 주세요.';
    } finally {
      _setBusy(false);
    }
  }

  @override
  Future<void> signOut() async {
    final client = _client;
    if (client == null || _busy) return;
    _setBusy(true);
    try {
      await client.auth.signOut();
      _session = null;
      _error = null;
    } on AuthException catch (error) {
      _error = error.message;
    } on Exception {
      _error = '로그아웃하지 못했어요. 다시 시도해 주세요.';
    } finally {
      _setBusy(false);
    }
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
