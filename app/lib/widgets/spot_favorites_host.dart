import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../auth/chat_auth.dart';
import '../controllers/spot_favorites_controller.dart';
import '../i18n/i18n.dart';
import '../models/spot.dart';
import '../theme.dart';

/// 카드 오른쪽 위에 놓는 ♡. 찜 여부가 바뀌면 이 버튼만 다시 그립니다.
class SpotFavoriteHeart extends StatelessWidget {
  const SpotFavoriteHeart({super.key, required this.controller, required this.spot, required this.onToggle});
  final SpotFavoritesController controller;
  final Spot spot;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final on = controller.isFavorite(spot.id);
        return Material(
          color: AppColors.surface.withValues(alpha: 0.9),
          shape: const CircleBorder(),
          child: IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: context.t(on ? 'spotFav.remove' : 'spotFav.add', params: {'name': spot.title}),
            icon: Icon(on ? Icons.favorite : Icons.favorite_border, size: 20, color: AppColors.primary),
            onPressed: onToggle,
          ),
        );
      },
    );
  }
}

/// 관광지 카드 목록이 있는 화면(홈 · 탐색)에 섞어 쓰는 도우미.
/// 화면 하나가 찜 컨트롤러를 한 번만 만들어(카드마다 서버를 부르지 않게) 카드의 ♡ 에 나눠 줍니다.
/// didChangeDependencies 에서 [startSpotFavorites], dispose 에서 [disposeSpotFavorites] 를 부르세요.
mixin SpotFavoritesHost<T extends StatefulWidget> on State<T> {
  late final SpotFavoritesController spotFavorites;
  late final ChatAuth _favAuth;
  bool _favStarted = false;

  void startSpotFavorites() {
    if (_favStarted) return;
    _favStarted = true;
    final scope = AppScope.of(context);
    spotFavorites = SpotFavoritesController(api: scope.api);
    // 로그인 · 로그아웃은 주제 상담 화면에서 하므로, 바뀔 때마다 찜을 그 사람 것으로 맞춥니다.
    _favAuth = scope.auth..addListener(_syncSpotFavorites);
    _syncSpotFavorites();
  }

  void _syncSpotFavorites() => spotFavorites.loadFor(_favAuth.accessToken);

  void disposeSpotFavorites() {
    if (!_favStarted) return;
    _favAuth.removeListener(_syncSpotFavorites);
    spotFavorites.dispose();
  }

  /// 카드의 ♡ 로 쓸 위젯. 로그인 설정이 없는 환경에서는 null(카드가 ♡ 없이 그려짐).
  Widget? favoriteHeart(Spot spot) {
    if (!_favAuth.configured) return null;
    return SpotFavoriteHeart(controller: spotFavorites, spot: spot, onToggle: () => _toggleSpotFavorite(spot.id));
  }

  /// 로그인하지 않고 ♡ 를 누르면 찜하지 않고 로그인 안내를 보여 줍니다(상세 화면의 ♡ 와 같음).
  void _toggleSpotFavorite(int spotId) {
    if (_favAuth.accessToken == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.t('spotFav.loginNeeded')),
          action: SnackBarAction(
            label: context.t('spotFav.goLogin'),
            onPressed: () => AppScope.of(context).shell.goTab(ShellController.chatTab),
          ),
        ),
      );
      return;
    }
    spotFavorites.toggle(spotId);
  }
}
