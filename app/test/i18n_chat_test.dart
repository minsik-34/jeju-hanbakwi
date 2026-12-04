import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/i18n/i18n.dart';
import 'package:jeju_hanbakwi/i18n/lang_hint.dart';
import 'package:jeju_hanbakwi/i18n/strings_chat.dart';

Set<String> _placeholders(String text) =>
    RegExp(r'\{(\w+)\}').allMatches(text).map((m) => m[1]!).toSet();

void main() {
  test('상담 · 플래너 문구는 네 언어가 모두 있고 {자리표시}가 같다', () {
    expect(kChatStrings, isNotEmpty);
    kChatStrings.forEach((key, row) {
      expect(row.length, 4, reason: key);
      for (final entry in row) {
        expect(entry.trim(), isNotEmpty, reason: key);
      }
      final base = _placeholders(row[0]);
      for (var i = 1; i < 4; i++) {
        expect(_placeholders(row[i]), base, reason: '$key [$i]');
      }
    });
  });

  test('한국어 칸은 브랜드 글과 같아 한국어 화면이 그대로다', () {
    expect(kChatStrings['chat.intro']![0], Brand.chatIntro);
    expect(kChatStrings['chat.title']![0], Brand.chatTitle);
    expect(kChatStrings['chat.greeting']![0], Brand.chatGreeting);
    expect(kChatStrings['chat.disclaimer']![0], Brand.chatDisclaimer);
  });

  test('오류 문구는 한국어 글로 찾아 번역된다', () {
    expect(translateText(AppLang.en, '서버에 연결할 수 없어요. 잠시 뒤에 다시 시도해 주세요.'),
        contains('server'));
    expect(translateText(AppLang.en, '목록에 없는 글'), '목록에 없는 글');
  });

  test('langHint: 한국어는 비고, 나머지는 언어 이름이 들어간다', () {
    expect(langHint(AppLang.ko), '');
    expect(langHint(AppLang.en), contains('English'));
    expect(langHint(AppLang.ja), contains('日本語'));
    expect(langHint(AppLang.zh), contains('中文'));
  });
}
