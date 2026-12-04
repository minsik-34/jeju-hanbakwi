import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/i18n/strings_explore.dart';
import 'package:jeju_hanbakwi/i18n/strings_home.dart';

Set<String> _placeholders(String s) =>
    RegExp(r'\{(\w+)\}').allMatches(s).map((m) => m[1]!).toSet();

void main() {
  final all = {...kHomeStrings, ...kExploreStrings};

  test('문구 줄은 4개 언어가 모두 채워져 있다', () {
    for (final e in all.entries) {
      expect(e.value.length, 4, reason: e.key);
      for (final text in e.value) {
        expect(text.trim().isNotEmpty, true, reason: e.key);
      }
    }
  });

  test('네 언어의 {자리표시자} 가 같다', () {
    for (final e in all.entries) {
      final base = _placeholders(e.value[0]);
      for (final text in e.value) {
        expect(_placeholders(text), base, reason: e.key);
      }
    }
  });
}
