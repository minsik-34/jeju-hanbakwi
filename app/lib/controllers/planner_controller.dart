import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../i18n/i18n.dart';
import '../i18n/lang_hint.dart';
import '../models/plan.dart';
import 'safe_notifier.dart';

class PlannerController extends ChangeNotifier with SafeNotifier {
  PlannerController({required ApiClient api}) : _api = api;

  final ApiClient _api;
  bool loading = false;
  String? error;
  PlanResult? result;

  Future<void> createPlan({
    required String message,
    required int days,
    String? companions,
    DateTime? startDate,
    List<String> include = const [],
    List<int> spotIds = const [],
    AppLang lang = AppLang.ko,
  }) async {
    if (loading) return;
    loading = true;
    error = null;
    result = null;
    notifyListeners();

    try {
      result = await _api.createPlan(
        // 안내 글은 서버로 보내는 요청에만 붙입니다(화면 · 저장 글에는 없음).
        message: '$message${langHint(lang)}',
        days: days,
        companions: companions,
        startDate: startDate,
        include: include,
        spotIds: spotIds,
      );
    } on ApiException catch (e) {
      error = e.message;
    } finally {
      if (!isDisposed) {
        loading = false;
        notifyListeners();
      }
    }
  }
}
