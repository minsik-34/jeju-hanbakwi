import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/plan.dart';
import 'safe_notifier.dart';

/// 저장한 일정: 목록 · 저장 · 지우기. 웹의 hooks/useTrips.ts 와 같은 일을 합니다.
/// 화면이 로그인 토큰을 loadFor 로 넘기고, null 이면(로그아웃) 모두 비웁니다.
/// notice · error 는 한국어 글이고 화면이 context.tx 로 번역합니다.
class TripsController extends ChangeNotifier with SafeNotifier {
  TripsController({required ApiClient api}) : _api = api;

  final ApiClient _api;
  String? _token;

  List<SavedTrip> trips = [];
  bool loading = false;
  String? listError;
  bool busy = false;
  String? notice;
  String? error;

  /// 방금 저장한 일정 번호. 같은 결과를 두 번 저장하지 않게 버튼을 바꾸는 데 씁니다.
  int? savedId;

  Future<void> loadFor(String? accessToken, {bool fetch = true}) async {
    if (accessToken == _token) return;
    _token = accessToken;
    trips = [];
    listError = null;
    resetSaved();
    if (fetch) await reload();
  }

  Future<void> reload() async {
    final token = _token;
    if (token == null) return;
    loading = true;
    listError = null;
    notifyListeners();
    try {
      final result = await _api.getTrips(token);
      if (isDisposed || token != _token) return;
      trips = result;
    } catch (e) {
      if (isDisposed || token != _token) return;
      listError = e is ApiException ? e.message : '일정을 불러오지 못했어요.';
    }
    loading = false;
    notifyListeners();
  }

  /// 새 일정이 나오면 저장 버튼을 처음 상태로 돌립니다.
  void resetSaved() {
    savedId = null;
    notice = null;
    error = null;
    notifyListeners();
  }

  Future<void> _run(Future<void> Function(String token) work, String failMessage) async {
    final token = _token;
    if (token == null || busy) return;
    busy = true;
    notice = null;
    error = null;
    notifyListeners();
    try {
      await work(token);
    } catch (e) {
      if (isDisposed || token != _token) return;
      error = e is ApiException ? e.message : failMessage;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> save(String title, List<PlanDay> itinerary) => _run((token) async {
    final trip = await _api.saveTrip(token, title, itinerary);
    savedId = trip.id;
    notice = '일정을 저장했어요.';
  }, '일정을 저장하지 못했어요. 잠시 뒤에 다시 시도해 주세요.');

  Future<void> remove(int id) => _run((token) async {
    await _api.deleteTrip(token, id);
    notice = '일정을 지웠어요.';
    await reload();
  }, '일정을 지우지 못했어요. 잠시 뒤에 다시 시도해 주세요.');
}
