import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'auth/chat_auth.dart';

/// 탐색 탭에 "이 조건으로 찾아 줘" 하고 전달하는 요청.
/// 같은 조건을 두 번 보내도 새 요청으로 보이도록 객체 자체를 비교합니다.
class ExploreRequest {
  final String q;
  final String theme;
  const ExploreRequest({this.q = '', this.theme = ''});
}

/// 탭 이동과 탭 사이 전달을 맡는 작은 컨트롤러.
/// 웹은 주소(/explore?q=&theme=)로 조건을 넘기지만, 앱에는 주소가 없어서 이 객체로 넘깁니다.
class ShellController extends ChangeNotifier {
  static const homeTab = 0;
  static const exploreTab = 1;
  static const plannerTab = 2;
  static const chatTab = 3;
  static const localTab = 4;

  int tab = homeTab;
  ExploreRequest? exploreRequest;
  // "찜한 곳으로 일정 짜기" 로 넘어왔다는 표시. 플래너 화면이 한 번 읽고 false 로 돌립니다.
  bool planWithFavorites = false;

  void goTab(int index) {
    tab = index;
    notifyListeners();
  }

  void goPlannerWithFavorites() {
    planWithFavorites = true;
    tab = plannerTab;
    notifyListeners();
  }

  void goExplore({String q = '', String theme = ''}) {
    exploreRequest = ExploreRequest(q: q, theme: theme);
    tab = exploreTab;
    notifyListeners();
  }
}

/// 화면 어디서든 api · 탭 컨트롤러를 꺼내 쓰게 해 주는 통로.
/// (provider 같은 패키지 없이 Flutter 기본 InheritedWidget 만 씁니다.)
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.api,
    required this.auth,
    required this.shell,
    required super.child,
  });

  final ApiClient api;
  final ChatAuth auth;
  final ShellController shell;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope 가 위젯 트리에 없어요.');
    return scope!;
  }

  // 안에 든 객체들은 바뀌지 않으므로 다시 그릴 필요가 없습니다.
  @override
  bool updateShouldNotify(AppScope oldWidget) => false;
}
