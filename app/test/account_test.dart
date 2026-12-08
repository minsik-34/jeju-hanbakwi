// 회원 탈퇴: api 호출 모양 · 컨트롤러(성공하면 로그아웃, 실패하면 그대로).
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:jeju_hanbakwi/controllers/account_controller.dart';

import 'api_client_test.dart' show clientWith, jsonResponse;
import 'support.dart';

void main() {
  test('deleteAccount 는 로그인 토큰을 실어 DELETE /me 를 부른다', () async {
    final seen = <Uri>[];
    String? method;
    String? authHeader;
    final api = clientWith((request) {
      method = request.method;
      authHeader = request.headers['Authorization'];
      return http.Response('', 204);
    }, seen);
    await api.deleteAccount('t1');
    expect(seen.single.path, '/me');
    expect(method, 'DELETE');
    expect(authHeader, 'Bearer t1');
  });

  test('deleteAccount 가 실패하면 서버 설명을 오류로 낸다', () async {
    final api = clientWith((_) => jsonResponse({'detail': '계정을 지우지 못했어요.'}, 503), <Uri>[]);
    await expectLater(api.deleteAccount('t1'), throwsA(isA<Object>().having((e) => e.toString(), 'text', contains('계정을 지우지 못했어요.'))));
  });

  test('성공하면 로그아웃까지, 로그인 전이면 아무것도 안 함', () async {
    final api = FakeApi();
    final controller = AccountController(api: api);
    var signedOut = 0;
    Future<void> signOut() async => signedOut++;

    expect(await controller.remove(null, signOut), isFalse);
    expect(api.deleteAccountCalls, 0);

    expect(await controller.remove('t1', signOut), isTrue);
    expect(api.deleteAccountCalls, 1);
    expect(signedOut, 1);
    expect(controller.busy, isFalse);
  });

  test('실패하면 로그아웃하지 않고 오류를 남긴다', () async {
    final api = FakeApi()..failDeleteAccount = true;
    final controller = AccountController(api: api);
    var signedOut = 0;
    Future<void> signOut() async => signedOut++;

    expect(await controller.remove('t1', signOut), isFalse);
    expect(signedOut, 0);
    expect(controller.error, isNotNull);
  });
}
