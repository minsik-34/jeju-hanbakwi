import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../local.dart' as local;
import '../models/local.dart';
import 'loader.dart';
import 'safe_notifier.dart';

/// 술 · 특산품 화면의 상태: 고른 달 · 고른 술 + 세 부분(제철 · 전통주 · 양조장)의 불러오기.
/// 웹처럼 세 부분이 따로 불러오고 따로 실패합니다. 한 곳이 실패해도 나머지는 보입니다.
class LocalController extends ChangeNotifier with SafeNotifier {
  LocalController({required ApiClient api, int? month}) : month = month ?? local.currentMonth() {
    season = Loader(() => api.getSeason(this.month));
    drinks = Loader(api.getDrinks);
    breweries = Loader(api.getBreweries);
  }

  int month; // 처음에는 한국 시간 이번 달
  String drink = ''; // 빈 글자 = 모든 양조장

  late final Loader<Season> season;
  late final Loader<DrinkList> drinks;
  late final Loader<BreweryList> breweries;

  /// 세 부분을 한꺼번에 듣고 싶은 화면용.
  Listenable get all => Listenable.merge([this, season, drinks, breweries]);

  /// 맨 위 학습용 · 음주 안내. 서버가 보내 준 글을 그대로 씁니다(먼저 도착한 쪽).
  String? get notice => season.data?.notice ?? drinks.data?.notice ?? breweries.data?.notice;

  /// 고른 술을 빚는 양조장.
  List<Brewery> get visibleBreweries => local.breweriesFor(breweries.data?.items ?? const [], drink);

  Future<void> start() => Future.wait([season.load(), drinks.load(), breweries.load()]);

  Future<void> setMonth(int value) {
    month = value;
    notifyListeners();
    return season.load();
  }

  void setDrink(String value) {
    drink = value;
    notifyListeners();
  }

  @override
  void dispose() {
    season.dispose();
    drinks.dispose();
    breweries.dispose();
    super.dispose();
  }
}
