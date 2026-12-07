import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/review.dart';
import 'safe_notifier.dart';

/// 관광지 후기: 목록(커서로 더 보기) · 내 후기 · 쓰기/고치기/지우기. 웹의 hooks/useReviews.ts 와 같은 일을 합니다.
/// 로그인하지 않았으면(토큰이 null) 내 후기는 서버를 부르지 않습니다.
class ReviewsController extends ChangeNotifier with SafeNotifier {
  ReviewsController({required ApiClient api, required this.spotId}) : _api = api;

  final ApiClient _api;
  final int spotId;

  List<Review> items = [];
  int total = 0;
  double? average;
  String? nextCursor;
  bool loading = true;
  String? error;
  bool loadingMore = false;
  String? moreError;

  MyReview? mine;
  bool mineLoading = false;
  bool saving = false;
  String? saveError;

  String? _token;
  int _seq = 0;

  bool get signedIn => _token != null;
  bool get hasMore => nextCursor != null;

  /// 목록을 처음부터 다시 받습니다.
  Future<void> load() async {
    final mineSeq = ++_seq;
    loading = true;
    error = null;
    moreError = null;
    notifyListeners();
    try {
      final page = await _api.getReviews(spotId);
      if (isDisposed || mineSeq != _seq) return;
      items = page.items;
      total = page.total;
      average = page.average;
      nextCursor = page.nextCursor;
    } on ApiException catch (e) {
      if (isDisposed || mineSeq != _seq) return;
      error = e.message;
      items = [];
    }
    loading = false;
    notifyListeners();
  }

  /// 목록 끝에서 "더 보기". 같은 쪽을 두 번 받지 않습니다.
  Future<void> loadMore() async {
    final cursor = nextCursor;
    if (cursor == null || loadingMore) return;
    final mineSeq = _seq;
    loadingMore = true;
    moreError = null;
    notifyListeners();
    try {
      final page = await _api.getReviews(spotId, cursor: cursor);
      if (isDisposed || mineSeq != _seq) return;
      items = [...items, ...page.items];
      nextCursor = page.nextCursor;
    } on ApiException catch (e) {
      if (isDisposed || mineSeq != _seq) return;
      moreError = e.message;
    }
    loadingMore = false;
    notifyListeners();
  }

  /// 로그인한 사람이 바뀌면(로그아웃 포함) 이전 사람의 후기를 지우고 내 후기를 다시 불러옵니다.
  Future<void> loadFor(String? accessToken) async {
    if (accessToken == _token) return;
    _token = accessToken;
    mine = null;
    saveError = null;
    mineLoading = accessToken != null;
    notifyListeners();
    if (accessToken != null) await _loadMine(accessToken);
  }

  Future<void> _loadMine(String token) async {
    try {
      final review = await _api.getMyReview(token, spotId);
      if (isDisposed || token != _token) return;
      mine = review;
    } on ApiException catch (e) {
      if (isDisposed || token != _token) return;
      saveError = e.message;
    }
    mineLoading = false;
    notifyListeners();
  }

  /// 성공하면 true. 실패하면 [saveError] 에 이유가 남습니다.
  Future<bool> save(int rating, String body) => _change((token) => _api.saveReview(token, spotId, rating, body.trim()));

  Future<bool> remove() => _change((token) => _api.deleteReview(token, spotId));

  /// 쓰기 · 고치기 · 지우기가 끝나면 목록과 내 후기를 서버에서 다시 받습니다.
  Future<bool> _change(Future<void> Function(String token) work) async {
    final token = _token;
    if (token == null || saving) return false;
    saving = true;
    saveError = null;
    notifyListeners();
    try {
      await work(token);
    } on ApiException catch (e) {
      if (isDisposed || token != _token) return false;
      saving = false;
      saveError = e.message;
      notifyListeners();
      return false;
    }
    if (isDisposed || token != _token) return false;
    await Future.wait([load(), _loadMine(token)]);
    saving = false;
    notifyListeners();
    return true;
  }
}
