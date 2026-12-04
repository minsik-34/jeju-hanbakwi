import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_scope.dart';
import '../auth/chat_auth.dart';
import '../brand.dart';
import '../controllers/chat_controller.dart';
import '../controllers/consent_controller.dart';
import '../models/chat.dart';
import '../theme.dart';
import '../widgets/state_views.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const _examples = [
    '오메기술과 고소리술의 차이는 뭐야?',
    '빙떡과 어울리는 제주 전통주를 추천해 줘',
    '겨울에 나는 제주 특산품은 뭐야?',
  ];

  final _input = TextEditingController();
  final _personalApiKey = TextEditingController();
  late final ChatController _controller;
  late final ConsentController _consent;
  late final ChatAuth _auth;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final scope = AppScope.of(context);
    _auth = scope.auth;
    _consent = ConsentController(api: scope.api);
    _controller = ChatController(
      api: scope.api,
      auth: _auth,
      onConsentRequired: _consent.reload,
    );
    _auth.addListener(_clearOnSignOut);
    _lastAccessToken = _auth.accessToken;
    // 로그인(= 가입) 상태면 동의했는지 서버에 묻습니다.
    _consent.loadFor(_auth.accessToken);
  }

  String? _lastAccessToken;

  void _clearOnSignOut() {
    final accessToken = _auth.accessToken;
    if (accessToken == null && _lastAccessToken != null) {
      _controller.clear();
      _personalApiKey.clear();
    }
    if (accessToken != _lastAccessToken) _consent.loadFor(accessToken);
    _lastAccessToken = accessToken;
  }

  @override
  void dispose() {
    _input.dispose();
    _personalApiKey.dispose();
    _auth.removeListener(_clearOnSignOut);
    _controller.dispose();
    _consent.dispose();
    super.dispose();
  }

  Future<void> _send([String? value]) async {
    final question = (value ?? _input.text).trim();
    if (question.isEmpty || _controller.loading) return;
    _input.clear();
    await _controller.send(
      question,
      personalApiKey: _personalApiKey.text.trim().isEmpty
          ? null
          : _personalApiKey.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: CenteredBody(
      child: AnimatedBuilder(
        animation: Listenable.merge([_controller, _auth, _consent]),
        builder: (context, _) => !_auth.configured
            ? _configurationRequired()
            : _auth.accessToken == null
            ? _loginRequired()
            : _consentGate(),
      ),
    ),
  );

  Widget _configurationRequired() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      _intro(),
      const SizedBox(height: 12),
      const Text(
        'Supabase 공개 URL과 공개 키를 앱 설정에 추가해야 Google 로그인을 사용할 수 있어요.',
        style: TextStyle(color: AppColors.muted),
      ),
    ],
  );

  Widget _loginRequired() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      _intro(),
      const SizedBox(height: 12),
      const Text('무료 상담을 시작하려면 Google 계정으로 로그인해 주세요.'),
      if (_auth.error case final error?)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            error,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: _auth.busy ? null : _auth.signInWithGoogle,
        icon: const Icon(Icons.login),
        label: Text(_auth.busy ? '로그인 화면을 여는 중...' : 'Google로 로그인'),
      ),
    ],
  );

  /// 로그인 뒤: 동의 확인 중 → 오류 → 동의서 → 상담 순서로 보여 줍니다.
  Widget _consentGate() {
    final status = _consent.status;
    if (status == null) {
      if (_consent.error case final error? when !_consent.loading) {
        return ErrorView(message: error, onRetry: _consent.reload);
      }
      return const LoadingView(message: '동의 상태를 확인하고 있어요...');
    }
    return status.agreed ? _chatBody() : _consentForm(status.version);
  }

  Widget _consentForm(String version) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        Brand.consentTitle,
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 6),
      Text(
        'AI 상담을 쓰려면 아래 내용에 동의해 주세요. (동의서 버전 $version)',
        style: const TextStyle(color: AppColors.muted),
      ),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (label, value) in Brand.consentTable) ...[
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(value, style: const TextStyle(color: AppColors.muted)),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
      const Text(
        Brand.consentRefusal,
        style: TextStyle(color: AppColors.muted, height: 1.5),
      ),
      const SizedBox(height: 8),
      CheckboxListTile(
        value: _consent.canAgree,
        onChanged: (_) => _consent.toggleAll(),
        title: const Text(
          '모두 동의합니다',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        controlAffinity: ListTileControlAffinity.leading,
      ),
      CheckboxListTile(
        value: _consent.privacyChecked,
        onChanged: (value) => _consent.setPrivacy(value ?? false),
        title: const Text(Brand.consentPrivacyItem),
        controlAffinity: ListTileControlAffinity.leading,
      ),
      CheckboxListTile(
        value: _consent.over14Checked,
        onChanged: (value) => _consent.setOver14(value ?? false),
        title: const Text(Brand.consentOver14Item),
        controlAffinity: ListTileControlAffinity.leading,
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: _openPrivacyPolicy,
          child: const Text('개인정보 처리방침 전체 보기'),
        ),
      ),
      if (_consent.error case final error?)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            error,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      FilledButton(
        onPressed: _consent.canAgree && !_consent.saving
            ? _consent.agree
            : null,
        child: Text(_consent.saving ? '저장하고 있어요...' : '동의하고 시작하기'),
      ),
      TextButton(
        onPressed: _auth.busy ? null : _auth.signOut,
        child: const Text('동의하지 않고 로그아웃'),
      ),
    ],
  );

  Future<void> _openPrivacyPolicy() async {
    final opened = await launchUrl(
      Uri.parse(Brand.privacyPolicyUrl),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('처리방침 화면을 열지 못했어요.')));
    }
  }

  Future<void> _confirmWithdraw() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('동의 철회'),
        content: const Text('동의를 철회하면 AI 상담을 쓸 수 없어요. 철회할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('철회'),
          ),
        ],
      ),
    );
    if (ok == true) {
      _controller.clear();
      await _consent.withdraw();
    }
  }

  Widget _chatBody() => Column(
    children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          children: [
            _intro(),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _consent.saving ? null : _confirmWithdraw,
                  child: const Text('동의 철회'),
                ),
                TextButton(
                  onPressed: _auth.busy ? null : _auth.signOut,
                  child: const Text('로그아웃'),
                ),
              ],
            ),
            Text(
              '무료 상담 남은 횟수: ${_controller.freeRemaining}회',
              style: const TextStyle(color: AppColors.muted),
            ),
            if (_controller.requiresPersonalKey) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _personalApiKey,
                obscureText: true,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'AI Studio 개인 API 키',
                  helperText: '키는 현재 화면에만 보관하며 서버에 저장하지 않습니다.',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (_controller.messages.isEmpty) _greeting(),
            for (final message in _controller.messages) _message(message),
            if (_controller.loading)
              const Padding(
                padding: EdgeInsets.all(12),
                child: LoadingView(message: '답변을 생각하고 있어요...'),
              ),
            if (_controller.error case final error?)
              ErrorView(
                message: error,
                onRetry: () => _controller.retry(
                  personalApiKey: _personalApiKey.text.trim().isEmpty
                      ? null
                      : _personalApiKey.text.trim(),
                ),
              ),
            if (_controller.messages.isEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                '예시 질문',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              for (final example in _examples)
                Align(
                  alignment: Alignment.centerLeft,
                  child: ActionChip(
                    label: Text(example),
                    onPressed: _controller.loading
                        ? null
                        : () => _send(example),
                  ),
                ),
            ],
          ],
        ),
      ),
      _composer(),
    ],
  );

  Widget _intro() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: AppDecorations.heroGradient,
      borderRadius: BorderRadius.circular(AppRadius.card),
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
    ),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Brand.chatIntro,
          style: TextStyle(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 8),
        Text(
          Brand.chatTitle,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 6),
        Text(
          Brand.chatDisclaimer,
          style: TextStyle(color: AppColors.muted, height: 1.5),
        ),
      ],
    ),
  );

  Widget _greeting() => const Align(
    alignment: Alignment.centerLeft,
    child: Card(
      child: Padding(
        padding: EdgeInsets.all(14),
        child: Text(Brand.chatGreeting),
      ),
    ),
  );

  Widget _message(ChatTurn message) => Align(
    alignment: message.role == 'user'
        ? Alignment.centerRight
        : Alignment.centerLeft,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 620),
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: message.role == 'user' ? AppColors.primary : AppColors.sand,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Text(
        message.content,
        style: TextStyle(
          color: message.role == 'user' ? Colors.white : AppColors.ink,
          height: 1.45,
        ),
      ),
    ),
  );

  Widget _composer() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: _input,
            minLines: 1,
            maxLines: 4,
            maxLength: 500,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
            decoration: const InputDecoration(
              hintText: '전통주·특산품에 관해 물어보세요',
              border: OutlineInputBorder(),
              counterText: '',
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: '질문 보내기',
          onPressed: _controller.loading ? null : _send,
          icon: const Icon(Icons.send),
        ),
      ],
    ),
  );
}
