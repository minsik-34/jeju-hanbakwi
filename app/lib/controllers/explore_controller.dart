import '../api/api_client.dart';
import '../models/spot.dart';
import '../spots.dart';
import 'loader.dart';

/// 탐색 화면의 상태: 검색어 · 테마 + 서버에서 받은 관광지 목록.
/// 서버에는 거르기가 없어서 목록은 한 번만 받고, 조건이 바뀌면 받은 목록을 다시 거르기만 합니다.
class ExploreController extends Loader<List<Spot>> {
  ExploreController({required ApiClient api}) : super(api.getSpots);

  String query = '';
  String theme = '';

  /// 지금 조건에 맞는 관광지.
  List<Spot> get visible => findSpots(data ?? const [], q: query, theme: theme);

  void search(String text) {
    query = text.trim();
    notifyListeners();
  }

  /// 같은 테마를 다시 고르면 선택이 풀립니다(웹의 테마 칩과 같음).
  void toggleTheme(String value) {
    theme = theme == value ? '' : value;
    notifyListeners();
  }

  /// 홈 · 상세에서 "이 조건으로 찾아 줘" 하고 보낸 요청.
  void apply({String q = '', String theme = ''}) {
    query = q.trim();
    this.theme = theme;
    notifyListeners();
  }
}
