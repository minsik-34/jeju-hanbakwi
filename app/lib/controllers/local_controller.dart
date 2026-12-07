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
    products = Loader(api.getProducts);
    breweries = Loader(api.getBreweries);
    gift = Loader(() => api.getGift(budget: giftBudget, recipient: giftRecipient, drink: giftDrink, month: this.month));
  }

  int month; // 처음에는 한국 시간 이번 달
  String drink = ''; // 빈 글자 = 모든 양조장

  late final Loader<Season> season;
  late final Loader<DrinkList> drinks;
  late final Loader<ProductList> products; // 제철 달력(모든 특산품)
  late final Loader<BreweryList> breweries;
  late final Loader<GiftList> gift;

  // 선물 고르기에서 고른 값. 바꾸면 그 값으로 다시 불러옵니다.
  String giftBudget = 'mid';
  String giftRecipient = '친구';
  bool giftDrink = false;

  /// 세 부분을 한꺼번에 듣고 싶은 화면용.
  Listenable get all => Listenable.merge([this, season, drinks, products, breweries, gift]);

  /// 맨 위 학습용 · 음주 안내. 서버가 보내 준 글을 그대로 씁니다(먼저 도착한 쪽).
  String? get notice => season.data?.notice ?? drinks.data?.notice ?? breweries.data?.notice;

  /// 고른 술을 빚는 양조장.
  List<Brewery> get visibleBreweries => local.breweriesFor(breweries.data?.items ?? const [], drink);

  Future<void> start() => Future.wait([season.load(), drinks.load(), products.load(), breweries.load(), gift.load()]);

  /// 달을 바꾸면 제철과 선물(그 달 제철로 고름)을 다시 부릅니다.
  Future<void> setMonth(int value) {
    month = value;
    notifyListeners();
    return Future.wait([season.load(), gift.load()]);
  }

  Future<void> setGift({String? budget, String? recipient, bool? drink}) {
    giftBudget = budget ?? giftBudget;
    giftRecipient = recipient ?? giftRecipient;
    giftDrink = drink ?? giftDrink;
    notifyListeners();
    return gift.load();
  }

  void setDrink(String value) {
    drink = value;
    notifyListeners();
  }

  @override
  void dispose() {
    season.dispose();
    drinks.dispose();
    products.dispose();
    breweries.dispose();
    gift.dispose();
    super.dispose();
  }
}
