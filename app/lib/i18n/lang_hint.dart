import 'i18n.dart';

/// 서버의 AI 가 한국어로만 답하지 않도록, 요청 글 뒤에 붙이는 안내.
/// 화면에 보이거나 저장되는 글에는 붙이지 않고 서버로 보내는 요청에만 씁니다.
String langHint(AppLang lang) {
  final name = switch (lang) {
    AppLang.ko => null,
    AppLang.en => 'English',
    AppLang.ja => '日本語',
    AppLang.zh => '中文',
  };
  if (name == null) return '';
  return '\n\n(Please answer in $name. Keep place names as registered, in Korean, with a short translation in parentheses if helpful.)';
}
