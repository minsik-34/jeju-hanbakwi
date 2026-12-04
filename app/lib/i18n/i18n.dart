import 'package:flutter/material.dart';

import 'strings.dart';

/// 앱 화면 언어. 웹의 `web/src/lib/i18n/core.ts` 와 같은 네 가지입니다.
enum AppLang {
  ko('한국어'),
  en('English'),
  ja('日本語'),
  zh('中文');

  const AppLang(this.label);
  final String label;
}

/// 지금 고른 언어를 들고 있다가, 바뀌면 화면들이 다시 그려지게 알립니다.
/// 고른 언어는 앱을 다시 켜면 한국어로 돌아옵니다(저장하려면 shared_preferences 같은 패키지가 필요해 아직 안 넣음).
class LanguageController extends ChangeNotifier {
  AppLang _lang = AppLang.ko;
  AppLang get lang => _lang;

  void set(AppLang next) {
    if (next == _lang) return;
    _lang = next;
    notifyListeners();
  }
}

/// 화면 어디서든 언어를 꺼내 쓰는 통로. 언어가 바뀌면 이것을 읽는 화면만 다시 그려집니다.
class LanguageScope extends InheritedNotifier<LanguageController> {
  const LanguageScope({
    super.key,
    required LanguageController controller,
    required super.child,
  }) : super(notifier: controller);

  /// 통로가 없으면(테스트에서 화면 하나만 띄울 때 등) null.
  static LanguageController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LanguageScope>()?.notifier;
}

/// 문구 목록에서 글을 찾습니다. 그 언어 칸이 비었으면 한국어, 키가 없으면 키 이름을 돌려줍니다.
/// 글 안의 {이름} 은 params 로 바꿔 넣습니다.
String translate(AppLang lang, String key, {Map<String, Object>? params}) {
  final row = kStrings[key];
  var text = row == null
      ? key
      : (row[lang.index].isNotEmpty ? row[lang.index] : row[0]);
  if (params != null) {
    text = text.replaceAllMapped(
      RegExp(r'\{(\w+)\}'),
      (m) => params.containsKey(m[1]) ? '${params[m[1]]}' : m[0]!,
    );
  }
  return text;
}

/// 한국어 글(ko 칸)로 그 줄을 찾아 번역합니다. 컨트롤러가 만든 오류 문구처럼
/// 이미 한국어 글이 된 것을 화면에서 번역할 때 씁니다. 목록에 없으면 받은 글을 그대로 돌려줍니다.
String translateText(AppLang lang, String ko, {Map<String, Object>? params}) {
  final key = kKoIndex[ko];
  if (key == null) return ko;
  return translate(lang, key, params: params);
}

extension TranslateContext on BuildContext {
  AppLang get lang => LanguageScope.maybeOf(this)?.lang ?? AppLang.ko;

  /// 키로 찾기: context.t('home.title')
  String t(String key, {Map<String, Object>? params}) =>
      translate(lang, key, params: params);

  /// 한국어 글로 찾기: context.tx(controller.error)
  String tx(String ko) => translateText(lang, ko);
}
