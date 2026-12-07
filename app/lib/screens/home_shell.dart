import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../brand.dart';
import '../i18n/i18n.dart';
import '../theme.dart';
import '../widgets/language_menu.dart';
import 'explore_screen.dart';
import 'favorite_spots_screen.dart';
import 'trips_screen.dart';
import 'home_screen.dart';
import 'chat_screen.dart';
import 'local_screen.dart';
import 'planner_screen.dart';

/// 탭을 담는 틀(웹의 Header 와 같은 메뉴). 좁은 화면은 하단 탭, 넓은 화면은 왼쪽 메뉴.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  // 순서는 ShellController 의 탭 번호와 같습니다. label 은 번역 키입니다.
  static const _tabs = [
    (icon: Icons.home_outlined, selected: Icons.home, label: 'common.tabHome'),
    (
      icon: Icons.explore_outlined,
      selected: Icons.explore,
      label: 'common.tabExplore',
    ),
    (
      icon: Icons.auto_awesome_outlined,
      selected: Icons.auto_awesome,
      label: 'common.tabPlanner',
    ),
    (
      icon: Icons.chat_bubble_outline,
      selected: Icons.chat_bubble,
      label: 'common.tabChat',
    ),
    (
      icon: Icons.wine_bar_outlined,
      selected: Icons.wine_bar,
      label: 'common.tabLocal',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final shell = AppScope.of(context).shell;
    final language = LanguageScope.maybeOf(context);
    return ListenableBuilder(
      listenable: shell,
      builder: (context, _) {
        // IndexedStack: 탭을 바꿔도 각 화면이 상태(검색 결과, 고른 달)를 유지합니다.
        final body = IndexedStack(
          index: shell.tab,
          children: const [
            HomeScreen(),
            ExploreScreen(),
            PlannerScreen(),
            ChatScreen(),
            LocalScreen(),
          ],
        );
        final wide = MediaQuery.sizeOf(context).width >= 768;
        if (wide) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: shell.tab,
                  onDestinationSelected: shell.goTab,
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: AppColors.surface,
                  leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      Brand.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  trailing: language == null
                      ? null
                      : Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const _FavoriteSpotsButton(),
                                  const _TripsButton(),
                                  LanguageMenu(controller: language),
                                ],
                              ),
                            ),
                          ),
                        ),
                  destinations: [
                    for (final t in _tabs)
                      NavigationRailDestination(
                        icon: Icon(t.icon),
                        selectedIcon: Icon(t.selected),
                        label: Text(context.t(t.label)),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1, color: AppColors.line),
                Expanded(child: body),
              ],
            ),
          );
        }
        return Scaffold(
          // 좁은 화면: 언어 버튼을 오른쪽 위에 띄웁니다.
          body: Stack(
            children: [
              body,
              if (language != null)
                Positioned(
                  top: 0,
                  right: 8,
                  child: SafeArea(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _FavoriteSpotsButton(),
                        const _TripsButton(),
                        LanguageMenu(controller: language),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: SafeArea(
              top: false,
              child: NavigationBar(
                selectedIndex: shell.tab,
                onDestinationSelected: shell.goTab,
                destinations: [
                  for (final t in _tabs)
                    NavigationDestination(
                      icon: Icon(t.icon),
                      selectedIcon: Icon(t.selected),
                      label: context.t(t.label),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 찜한 관광지 화면 열기. 로그인 설정이 없는 환경에서는 숨깁니다.
class _FavoriteSpotsButton extends StatelessWidget {
  const _FavoriteSpotsButton();

  @override
  Widget build(BuildContext context) {
    if (!AppScope.of(context).auth.configured) return const SizedBox.shrink();
    return IconButton(
      tooltip: context.t('spotFav.nav'),
      icon: const Icon(Icons.favorite_border, color: AppColors.primary),
      onPressed: () => FavoriteSpotsScreen.open(context),
    );
  }
}

/// 저장한 일정(내 일정) 화면으로 가는 버튼. 로그인 설정이 없으면 숨깁니다.
class _TripsButton extends StatelessWidget {
  const _TripsButton();

  @override
  Widget build(BuildContext context) {
    if (!AppScope.of(context).auth.configured) return const SizedBox.shrink();
    return IconButton(
      tooltip: context.t('trips.nav'),
      icon: const Icon(Icons.bookmark_border, color: AppColors.primary),
      onPressed: () => TripsScreen.open(context),
    );
  }
}
