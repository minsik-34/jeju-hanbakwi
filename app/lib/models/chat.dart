import '../i18n/i18n.dart';

class ChatTurn {
  const ChatTurn({required this.role, required this.content});

  final String role;
  final String content;

  Map<String, String> toJson() => {'role': role, 'content': content};
}

class ChatResult {
  const ChatResult({
    required this.answer,
    required this.freeRemaining,
    required this.usedPersonalKey,
  });

  final String answer;
  final int freeRemaining;
  final bool usedPersonalKey;

  factory ChatResult.fromJson(Map<String, dynamic> json) => ChatResult(
    answer: json['answer'] as String,
    freeRemaining: json['free_remaining'] as int,
    usedPersonalKey: json['used_personal_key'] as bool,
  );
}

/// `GET /me/chats` 의 한 줄 — 저장한 상담 기록(제목 · 저장한 때).
class ChatLogSummary {
  const ChatLogSummary({required this.id, required this.title, required this.createdAt});

  final int id;
  final String title;
  final String createdAt;

  factory ChatLogSummary.fromJson(Map<String, dynamic> json) => ChatLogSummary(
    id: (json['id'] as num).toInt(),
    title: json['title'] as String,
    createdAt: json['created_at'] as String,
  );
}

/// `GET /me/chats/{id}` — 저장한 대화 전체(읽기만).
class ChatLog {
  const ChatLog({required this.id, required this.title, required this.createdAt, required this.messages});

  final int id;
  final String title;
  final String createdAt;
  final List<ChatTurn> messages;

  factory ChatLog.fromJson(Map<String, dynamic> json) => ChatLog(
    id: (json['id'] as num).toInt(),
    title: json['title'] as String,
    createdAt: json['created_at'] as String,
    messages: [
      for (final m in json['messages'] as List)
        ChatTurn(role: (m as Map)['role'] as String, content: m['content'] as String),
    ],
  );
}

/// AI 답이 하나라도 있고 답을 기다리는 중이 아닐 때만 "대화 저장"을 켭니다(웹 lib/format.ts 와 같음).
bool canSaveChat(List<ChatTurn> messages, bool loading) =>
    !loading && messages.any((m) => m.role == 'assistant');

/// "2026-12-04T04:40:17Z" → "12월 4일 13:40" (한국 시간).
/// 서버 시각은 UTC 이고, 한국은 서머타임이 없어 9시간을 더하면 됩니다(시간대 자료 없이 동작).
String formatSavedAt(String iso, {AppLang lang = AppLang.ko}) {
  final t = DateTime.parse(iso).toUtc().add(const Duration(hours: 9));
  String two(int n) => n.toString().padLeft(2, '0');
  return translate(lang, 'chat.savedAt', params: {
    'month': t.month,
    'day': t.day,
    'time': '${two(t.hour)}:${two(t.minute)}',
  });
}
