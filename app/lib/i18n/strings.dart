import 'strings_account.dart';
import 'strings_chat.dart';
import 'strings_common.dart';
import 'strings_explore.dart';
import 'strings_home.dart';
import 'strings_local.dart';
import 'strings_favorites.dart';
import 'strings_reviews.dart';
import 'strings_trips.dart';

/// 모든 문구. 줄 하나는 [한국어, English, 日本語, 中文] 순서입니다.
/// 키는 `화면.이름` 모양이고, 파일마다 맡은 접두사가 다릅니다(겹치면 아래에서 오류).
final Map<String, List<String>> kStrings = _merge([
  kCommonStrings,
  kHomeStrings,
  kExploreStrings,
  kLocalStrings,
  kReviewsStrings,
  kSpotFavoritesStrings,
  kTripsStrings,
  kChatStrings,
  kAccountStrings,
]);

/// 한국어 글 → 키. 이미 한국어 글이 된 문구를 번역할 때 씁니다.
final Map<String, String> kKoIndex = {
  for (final e in kStrings.entries) e.value[0]: e.key,
};

Map<String, List<String>> _merge(List<Map<String, List<String>>> parts) {
  final all = <String, List<String>>{};
  for (final part in parts) {
    for (final e in part.entries) {
      assert(!all.containsKey(e.key), '문구 키가 겹칩니다: ${e.key}');
      all[e.key] = e.value;
    }
  }
  return all;
}
