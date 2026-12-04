import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'auth/chat_auth.dart';
import 'app_scope.dart';
import 'brand.dart';
import 'i18n/i18n.dart';
import 'screens/home_shell.dart';
import 'theme.dart';

/// 앱의 뿌리. api 를 밖에서 받으므로 테스트에서 가짜 서버를 넣을 수 있습니다.
class JejuApp extends StatefulWidget {
  const JejuApp({super.key, required this.api, required this.auth});
  final ApiClient api;
  final ChatAuth auth;

  @override
  State<JejuApp> createState() => _JejuAppState();
}

class _JejuAppState extends State<JejuApp> {
  late final ShellController _shell = ShellController();
  late final LanguageController _language = LanguageController();

  @override
  void dispose() {
    _shell.dispose();
    _language.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 언어가 바뀌면 MaterialApp 의 locale 도 바꿔, 한자 글꼴이 일본어/중국어에 맞게 그려지게 합니다.
    return LanguageScope(
      controller: _language,
      child: AppScope(
        api: widget.api,
        auth: widget.auth,
        shell: _shell,
        child: ListenableBuilder(
          listenable: _language,
          builder: (context, _) => MaterialApp(
            title: Brand.name,
            debugShowCheckedModeBanner: false,
            theme: buildTheme(),
            locale: Locale(_language.lang.name),
            home: const HomeShell(),
          ),
        ),
      ),
    );
  }
}
