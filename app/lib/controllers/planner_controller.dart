import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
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
  }) async {
    if (loading) return;
    loading = true;
    error = null;
    result = null;
    notifyListeners();

    try {
      result = await _api.createPlan(
        message: message,
        days: days,
        companions: companions,
        startDate: startDate,
        include: include,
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
