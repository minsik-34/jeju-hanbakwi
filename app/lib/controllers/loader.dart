import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import 'safe_notifier.dart';

/// 서버에서 불러오기 + 불러오는 중 · 오류 · 다시 시도 상태 한 벌. 웹의 hooks/useApi.ts 에 해당합니다.
/// 화면은 이 객체만 보고 그리고, 서버를 직접 부르지 않습니다.
class Loader<T> extends ChangeNotifier with SafeNotifier {
  Loader(this._fetch);

  /// 불러올 일. 부를 때마다 새로 실행되므로, 바깥 값(고른 달 등)이 바뀌면 그 값으로 부릅니다.
  final Future<T> Function() _fetch;

  bool loading = true;
  String? error;
  T? data;

  /// 요청 번호. 달을 빠르게 바꿨을 때 늦게 도착한 옛 응답이 새 화면을 덮지 못하게 합니다.
  int _seq = 0;

  Future<void> load() async {
    final mine = ++_seq;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final value = await _fetch();
      if (isDisposed || mine != _seq) return;
      data = value;
    } on ApiException catch (e) {
      if (isDisposed || mine != _seq) return;
      error = e.message;
      data = null; // 오류일 때 옛 결과를 그대로 두면, 다른 달의 내용을 이번 달 것처럼 보이게 됩니다.
    }
    loading = false;
    notifyListeners();
  }
}
