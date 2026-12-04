import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/auth/chat_auth.dart';

void main() {
  test('비활성화된 Google 공급자 오류를 안내 문구로 바꾼다', () {
    expect(
      formatGoogleSignInError(
        'Unsupported provider: provider is not enabled',
      ),
      contains('Google 공급자'),
    );
  });

  test('그 외 로그인 오류는 그대로 보인다', () {
    expect(formatGoogleSignInError('네트워크 오류'), '네트워크 오류');
  });
}
