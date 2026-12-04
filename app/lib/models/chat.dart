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
