import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_scope.dart';
import '../auth/chat_auth.dart';
import '../brand.dart';
import '../controllers/account_controller.dart';
import '../controllers/chat_controller.dart';
import '../controllers/chat_logs_controller.dart';
import '../controllers/consent_controller.dart';
import '../i18n/i18n.dart';
import '../models/chat.dart';
import '../theme.dart';
import '../widgets/state_views.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const _examples = ['chat.ex1', 'chat.ex2', 'chat.ex3'];

  final _input = TextEditingController();
  final _personalApiKey = TextEditingController();
  late final ChatController _controller;
  late final ChatLogsController _logs;
  late final ConsentController _consent;
  late final AccountController _account;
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
    _account = AccountController(api: scope.api);
    _controller = ChatController(
      api: scope.api,
      auth: _auth,
      onConsentRequired: _consent.reload,
    );
    _logs = ChatLogsController(api: scope.api, onConsentRequired: _consent.reload);
    _auth.addListener(_clearOnSignOut);
    _lastAccessToken = _auth.accessToken;
    // 로그인(= 가입) 상태면 동의했는지 서버에 묻습니다.
    _consent.loadFor(_auth.accessToken);
    _consent.addListener(_syncLogs);
  }

  // 저장한 기록은 지금 동의서에 동의한 로그인 사용자에게만 보입니다.
  // 로그아웃하거나 동의를 철회하면(서버도 기록을 모두 지움) 화면의 목록도 비웁니다.
  void _syncLogs() => _logs.loadFor(_consent.status?.agreed == true ? _auth.accessToken : null);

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
    _consent.removeListener(_syncLogs);
    _logs.dispose();
    _controller.dispose();
    _consent.dispose();
    _account.dispose();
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
      lang: context.lang,
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: CenteredBody(
      child: AnimatedBuilder(
        animation: Listenable.merge([_controller, _auth, _consent, _logs, _account]),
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
      Text(
        context.t('chat.needSupabase'),
        style: const TextStyle(color: AppColors.muted),
      ),
    ],
  );

  Widget _loginRequired() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      _intro(),
      const SizedBox(height: 12),
      Text(context.t('chat.needLogin')),
      if (_auth.error case final error?)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            context.tx(error),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: _auth.busy ? null : _auth.signInWithGoogle,
        icon: const Icon(Icons.login),
        label: Text(
          context.t(_auth.busy ? 'chat.signInOpening' : 'chat.signInGoogle'),
        ),
      ),
    ],
  );

  /// 로그인 뒤: 동의 확인 중 → 오류 → 동의서 → 상담 순서로 보여 줍니다.
  Widget _consentGate() {
    final status = _consent.status;
    if (status == null) {
      if (_consent.error case final error? when !_consent.loading) {
        return ErrorView(message: context.tx(error), onRetry: _consent.reload);
      }
      return LoadingView(message: context.t('chat.checkingConsent'));
    }
    return status.agreed ? _chatBody() : _consentForm(status.version);
  }

  Widget _consentForm(String version) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      // 동의서 본문은 한국어 원문 그대로(동의서 버전과 맞아야 함). 다른 언어에는 그 사실만 알립니다.
      if (context.lang != AppLang.ko) ...[
        Text(
          context.t('chat.consentKoNotice'),
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 6),
      ],
      const Text(
        Brand.consentTitle,
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 6),
      Text(
        context.t('chat.consentLead', params: {'version': version}),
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
        title: Text(
          context.t('chat.agreeAll'),
          style: const TextStyle(fontWeight: FontWeight.w700),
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
          child: Text(context.t('chat.privacyFull')),
        ),
      ),
      if (_consent.error case final error?)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            context.tx(error),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      FilledButton(
        onPressed: _consent.canAgree && !_consent.saving
            ? _consent.agree
            : null,
        child: Text(
          context.t(_consent.saving ? 'chat.saving' : 'chat.agreeStart'),
        ),
      ),
      TextButton(
        onPressed: _auth.busy ? null : _auth.signOut,
        child: Text(context.t('chat.declineSignOut')),
      ),
      // 동의하지 않았어도 찜 · 일정이 남아 있을 수 있어 여기서도 탈퇴할 수 있게 합니다.
      TextButton(
        onPressed: _account.busy ? null : _confirmLeave,
        child: Text(context.t('account.leave')),
      ),
    ],
  );

  Future<void> _openPrivacyPolicy() async {
    final failText = context.t('chat.policyOpenFail');
    final opened = await launchUrl(
      Uri.parse(Brand.privacyPolicyUrl),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failText)));
    }
  }

  Future<void> _confirmWithdraw() async {
    // 다이얼로그는 화면 아래 새 길(route)이라 문구는 지금 언어로 미리 뽑아 둡니다.
    final title = context.t('chat.withdraw');
    final body = context.t('chat.withdrawBody');
    final cancel = context.t('chat.cancel');
    final withdraw = context.t('chat.withdrawBtn');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(withdraw),
          ),
        ],
      ),
    );
    if (ok == true) {
      _controller.clear();
      await _consent.withdraw();
    }
  }

  Future<void> _confirmLeave() async {
    // 되돌릴 수 없으므로 한 번 더 묻습니다. 문구는 다이얼로그를 열기 전에 지금 언어로 뽑아 둡니다.
    final title = context.t('account.leave');
    final body = context.t('account.leaveBody');
    final cancel = context.t('chat.cancel');
    final leave = context.t('account.leaveBtn');
    final done = context.t('account.done');
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(leave),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    _controller.clear();
    final left = await _account.remove(_auth.accessToken, _auth.signOut);
    if (!mounted) return;
    final failed = _account.error;
    messenger.showSnackBar(SnackBar(content: Text(left ? done : context.tx(failed ?? ''))));
  }

  Future<void> _confirmDeleteLog(ChatLogSummary log) async {
    final title = context.t('chat.deleteLog');
    final body = context.t('chat.deleteLogBody');
    final cancel = context.t('chat.cancel');
    final delete = context.t('chat.deleteBtn');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(delete)),
        ],
      ),
    );
    if (ok == true) await _logs.remove(log.id);
  }

  /// "대화 저장" 버튼과 결과 안내. 누를 때만 서버에 저장합니다.
  Widget _saveRow() => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Wrap(
      spacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: canSaveChat(_controller.messages, _controller.loading) && !_logs.busy
              ? () => _logs.save(List.of(_controller.messages))
              : null,
          icon: const Icon(Icons.bookmark_add_outlined),
          label: Text(context.t('chat.saveChat')),
        ),
        if (_logs.notice case final notice?) Text(context.tx(notice), style: const TextStyle(color: AppColors.muted)),
        if (_logs.error case final error?) Text(context.tx(error), style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ],
    ),
  );

  /// 저장한 상담 기록: 목록 → 열어 보기(읽기만) · 지우기
  Widget _savedChats() {
    final opened = _logs.opened;
    return Card(
      margin: const EdgeInsets.only(top: 20),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.history, size: 18, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(context.t('chat.savedTitle'), style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 8),
            if (_logs.loading)
              LoadingView(message: context.t('chat.logsLoading'))
            else if (_logs.listError case final error?)
              ErrorView(message: context.tx(error), onRetry: _logs.reload)
            else if (_logs.logs.isEmpty)
              Text(context.t('chat.logsEmpty'), style: const TextStyle(color: AppColors.muted))
            else
              for (final log in _logs.logs)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: !_logs.busy,
                  title: Text(log.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(formatSavedAt(log.createdAt, lang: context.lang)),
                  onTap: () => _logs.open(log.id),
                  trailing: IconButton(
                    tooltip: context.t('chat.deleteTooltip', params: {'title': log.title}),
                    onPressed: _logs.busy ? null : () => _confirmDeleteLog(log),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
            if (opened != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(opened.title, style: const TextStyle(fontWeight: FontWeight.w700))),
                        TextButton(onPressed: _logs.close, child: Text(context.t('chat.close'))),
                      ],
                    ),
                    for (final message in opened.messages) _message(message),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _chatBody() => Column(
    children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          children: [
            _intro(),
            Wrap(
              alignment: WrapAlignment.end,
              children: [
                TextButton(
                  onPressed: _consent.saving ? null : _confirmWithdraw,
                  child: Text(context.t('chat.withdraw')),
                ),
                TextButton(
                  onPressed: _account.busy ? null : _confirmLeave,
                  child: Text(context.t('account.leave')),
                ),
                TextButton(
                  onPressed: _auth.busy ? null : _auth.signOut,
                  child: Text(context.t('chat.signOut')),
                ),
              ],
            ),
            Text(
              context.t('chat.freeLeft', params: {'count': _controller.freeRemaining}),
              style: const TextStyle(color: AppColors.muted),
            ),
            if (_controller.requiresPersonalKey) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _personalApiKey,
                obscureText: true,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: context.t('chat.keyLabel'),
                  helperText: context.t('chat.keyHelper'),
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (_controller.messages.isEmpty) _greeting(),
            for (final message in _controller.messages) _message(message),
            if (_controller.loading)
              Padding(
                padding: const EdgeInsets.all(12),
                child: LoadingView(message: context.t('chat.thinking')),
              ),
            if (_controller.error case final error?)
              ErrorView(
                message: context.tx(error),
                onRetry: () => _controller.retry(
                  personalApiKey: _personalApiKey.text.trim().isEmpty
                      ? null
                      : _personalApiKey.text.trim(),
                  lang: context.lang,
                ),
              ),
            _saveRow(),
            if (_controller.messages.isEmpty) ...[
              const SizedBox(height: 12),
              Text(
                context.t('chat.exampleTitle'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              for (final exampleKey in _examples)
                Align(
                  alignment: Alignment.centerLeft,
                  child: ActionChip(
                    label: Text(context.t(exampleKey)),
                    onPressed: _controller.loading
                        ? null
                        : () => _send(context.t(exampleKey)),
                  ),
                ),
            ],
            _savedChats(),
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
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.t('chat.intro'),
          style: const TextStyle(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.t('chat.title'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          context.t('chat.disclaimer'),
          style: const TextStyle(color: AppColors.muted, height: 1.5),
        ),
      ],
    ),
  );

  Widget _greeting() => Align(
    alignment: Alignment.centerLeft,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Text(context.t('chat.greeting')),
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
            decoration: InputDecoration(
              hintText: context.t('chat.inputHint'),
              border: const OutlineInputBorder(),
              counterText: '',
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: context.t('chat.send'),
          onPressed: _controller.loading ? null : _send,
          icon: const Icon(Icons.send),
        ),
      ],
    ),
  );
}
