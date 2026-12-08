import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// 릴리스에 들어가는 매니페스트의 보안 설정이 실수로 바뀌지 않았는지 확인합니다.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('로그인 세션이 백업에 실리지 않게 allowBackup 을 끈다', () {
    expect(manifest, contains('android:allowBackup="false"'));
  });

  test('릴리스 매니페스트는 평문(http) 통신을 허용하지 않는다', () {
    expect(manifest, isNot(contains('usesCleartextTraffic="true"')));
  });
}
