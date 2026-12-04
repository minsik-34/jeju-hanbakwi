import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/i18n/strings_local.dart';

Set<String> _placeholders(String text) => RegExp(r'\{(\w+)\}').allMatches(text).map((m) => m[1]!).toSet();

void main() {
  test('local 문구는 모두 네 언어 칸이 차 있고 {자리표시}가 같다', () {
    expect(kLocalStrings, isNotEmpty);
    kLocalStrings.forEach((key, row) {
      expect(key.startsWith('local.'), isTrue, reason: key);
      expect(row.length, 4, reason: key);
      for (final text in row) {
        expect(text.trim(), isNotEmpty, reason: key);
      }
      final base = _placeholders(row[0]);
      for (var i = 1; i < 4; i++) {
        expect(_placeholders(row[i]), base, reason: '$key [$i]');
      }
    });
  });
}
