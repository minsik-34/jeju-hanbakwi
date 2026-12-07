// 내 주제(제주 술 · 특산품)의 응답 모양. docs/api.md 의 "내 주제" 절, 웹의 lib/types.ts 와 1:1 입니다.

List<String> _strings(Object? value) => ((value ?? const []) as List).cast<String>();
List<int> _ints(Object? value) => ((value ?? const []) as List).map((e) => (e as num).toInt()).toList();

/// 그 달에 피는 꽃.
class Flower {
  final String id;
  final String name;
  final List<int> months;
  final String story;

  const Flower({required this.id, required this.name, required this.months, required this.story});

  factory Flower.fromJson(Map<String, dynamic> json) => Flower(
    id: json['id'] as String,
    name: json['name'] as String,
    months: _ints(json['months']),
    story: (json['story'] ?? '') as String,
  );
}

/// 제주 전통주 한 가지.
class Drink {
  final String id;
  final String name;
  final String kind;
  final String strength; // 도수 (대략, 글)
  final String story;
  final String taste;
  final List<String> pairing; // 어울리는 음식

  const Drink({
    required this.id,
    required this.name,
    required this.kind,
    required this.strength,
    required this.story,
    required this.taste,
    required this.pairing,
  });

  factory Drink.fromJson(Map<String, dynamic> json) => Drink(
    id: json['id'] as String,
    name: json['name'] as String,
    kind: (json['kind'] ?? '') as String,
    strength: (json['strength'] ?? '') as String,
    story: (json['story'] ?? '') as String,
    taste: (json['taste'] ?? '') as String,
    pairing: _strings(json['pairing']),
  );
}

/// 특산품 한 가지. months 는 제철인 달.
class Product {
  final String id;
  final String name;
  final String kind;
  final String area;
  final List<int> months;
  final String note;

  // 사진(퍼블릭 도메인 · CC0, 같은 종류의 예시 사진). 없으면 null → 대체 그림
  final String? imageUrl;
  final String? imageCredit; // 있으면 화면에 "사진: …" 으로 반드시 표시
  final String? imageSourceUrl; // 원본 설명 쪽 주소(앱은 링크를 열 패키지를 쓰지 않아 보관만)

  const Product({
    required this.id,
    required this.name,
    required this.kind,
    required this.area,
    required this.months,
    required this.note,
    this.imageUrl,
    this.imageCredit,
    this.imageSourceUrl,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json['id'] as String,
    name: json['name'] as String,
    kind: (json['kind'] ?? '') as String,
    area: (json['area'] ?? '') as String,
    months: _ints(json['months']),
    note: (json['note'] ?? '') as String,
    imageUrl: json['image_url'] as String?,
    imageCredit: json['image_credit'] as String?,
    imageSourceUrl: json['image_source_url'] as String?,
  );
}

/// 양조장 한 곳. 위치는 대략이라 화면에서는 동네 이름만 보여 줍니다.
class Brewery {
  final String id;
  final String name;
  final String area;
  final String town;
  final double? lat;
  final double? lng;
  final List<String> drinks; // 빚는 술 이름 (Drink.name)
  final String note;

  const Brewery({
    required this.id,
    required this.name,
    required this.area,
    required this.town,
    this.lat,
    this.lng,
    required this.drinks,
    required this.note,
  });

  factory Brewery.fromJson(Map<String, dynamic> json) => Brewery(
    id: json['id'] as String,
    name: json['name'] as String,
    area: (json['area'] ?? '') as String,
    town: (json['town'] ?? '') as String,
    lat: (json['lat'] as num?)?.toDouble(),
    lng: (json['lng'] as num?)?.toDouble(),
    drinks: _strings(json['drinks']),
    note: (json['note'] ?? '') as String,
  );
}

// notice 는 학습용 · 음주 안내. 화면 맨 위에 늘 보여 줍니다.

/// `GET /local/drinks`
class DrinkList {
  final String notice;
  final List<Drink> items;

  const DrinkList({required this.notice, required this.items});

  factory DrinkList.fromJson(Map<String, dynamic> json) => DrinkList(
    notice: (json['notice'] ?? '') as String,
    items: (json['items'] as List).map((e) => Drink.fromJson(e as Map<String, dynamic>)).toList(),
  );
}

/// `GET /local/breweries`
class BreweryList {
  final String notice;
  final String? drink;
  final List<Brewery> items;

  const BreweryList({required this.notice, this.drink, required this.items});

  factory BreweryList.fromJson(Map<String, dynamic> json) => BreweryList(
    notice: (json['notice'] ?? '') as String,
    drink: json['drink'] as String?,
    items: (json['items'] as List).map((e) => Brewery.fromJson(e as Map<String, dynamic>)).toList(),
  );
}

/// `GET /local/season?month=` — 고른 달의 꽃과 제철 특산품.
class Season {
  final String notice;
  final int month;
  final List<Flower> flowers;
  final List<Product> products;

  const Season({required this.notice, required this.month, required this.flowers, required this.products});

  bool get isEmpty => flowers.isEmpty && products.isEmpty;

  factory Season.fromJson(Map<String, dynamic> json) => Season(
    notice: (json['notice'] ?? '') as String,
    month: (json['month'] as num).toInt(),
    flowers: (json['flowers'] as List).map((e) => Flower.fromJson(e as Map<String, dynamic>)).toList(),
    products: (json['products'] as List).map((e) => Product.fromJson(e as Map<String, dynamic>)).toList(),
  );
}

/// `GET /local/products` (달을 정하지 않으면 모든 특산품)
class ProductList {
  final String notice;
  final List<Product> items;

  const ProductList({required this.notice, required this.items});

  factory ProductList.fromJson(Map<String, dynamic> json) => ProductList(
    notice: (json['notice'] ?? '') as String,
    items: (json['items'] as List).map((e) => Product.fromJson(e as Map<String, dynamic>)).toList(),
  );
}

/// `GET /local/gift` 의 한 줄 — 제철 특산품(product) 또는 전통주(drink).
class GiftItem {
  final String type;
  final String id;
  final String name;
  final String kind;
  final String reason;

  const GiftItem({required this.type, required this.id, required this.name, required this.kind, required this.reason});

  bool get isDrink => type == 'drink';

  factory GiftItem.fromJson(Map<String, dynamic> json) => GiftItem(
    type: json['type'] as String,
    id: json['id'] as String,
    name: json['name'] as String,
    kind: (json['kind'] ?? '') as String,
    reason: json['reason'] as String,
  );
}

/// `GET /local/gift` — 가격 자료가 없어 예산은 고르는 개수(1~3개)입니다. note 에 그 안내가 옵니다.
class GiftList {
  final String notice;
  final int month;
  final String note;
  final List<GiftItem> items;

  const GiftList({required this.notice, required this.month, required this.note, required this.items});

  factory GiftList.fromJson(Map<String, dynamic> json) => GiftList(
    notice: (json['notice'] ?? '') as String,
    month: (json['month'] as num).toInt(),
    note: (json['note'] ?? '') as String,
    items: (json['items'] as List).map((e) => GiftItem.fromJson(e as Map<String, dynamic>)).toList(),
  );
}

/// `GET /me/local-favorites` — 찜한 술(drink) · 특산품(product). 최근에 찜한 순.
class LocalFavorite {
  final String type;
  final String id;
  final String name;

  const LocalFavorite({required this.type, required this.id, required this.name});

  factory LocalFavorite.fromJson(Map<String, dynamic> json) =>
      LocalFavorite(type: json['type'] as String, id: json['id'] as String, name: (json['name'] ?? '') as String);
}
