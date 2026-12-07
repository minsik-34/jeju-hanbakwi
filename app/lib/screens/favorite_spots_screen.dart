import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../auth/chat_auth.dart';
import '../controllers/spot_favorites_controller.dart';
import '../i18n/i18n.dart';
import '../theme.dart';
import '../widgets/spot_card.dart';
import '../widgets/spot_favorites_host.dart';
import '../widgets/state_views.dart';
import 'spot_detail_screen.dart';

/// 찜한 관광지 모아 보기(웹의 /favorites). 로그인해야 볼 수 있습니다.
class FavoriteSpotsScreen extends StatefulWidget {
  const FavoriteSpotsScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FavoriteSpotsScreen()));

  @override
  State<FavoriteSpotsScreen> createState() => _FavoriteSpotsScreenState();
}

class _FavoriteSpotsScreenState extends State<FavoriteSpotsScreen> {
  late final SpotFavoritesController _favorites;
  late final ChatAuth _auth;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final scope = AppScope.of(context);
    _favorites = SpotFavoritesController(api: scope.api);
    _auth = scope.auth..addListener(_sync);
    _sync();
  }

  void _sync() => _favorites.loadFor(_auth.accessToken);

  @override
  void dispose() {
    _auth.removeListener(_sync);
    _favorites.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('spotFav.title'))),
      body: ListenableBuilder(
        listenable: Listenable.merge([_auth, _favorites]),
        builder: (context, _) {
          if (_auth.accessToken == null) return _loginNeeded(context);
          if (_favorites.loading) return const LoadingView();
          if (_favorites.error != null) {
            return ErrorView(message: context.tx(_favorites.error!), onRetry: _favorites.reload);
          }
          final spots = _favorites.spots;
          if (spots.isEmpty) {
            return EmptyView(message: context.t('spotFav.empty'), hint: context.t('spotFav.emptyHint'));
          }
          return CenteredBody(
            maxWidth: 760,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: spots.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                // 맨 위: 찜한 곳으로 일정 짜기(플래너 탭으로 넘어가 찜한 곳 안에서만 짭니다).
                if (i == 0) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).popUntil((route) => route.isFirst);
                        AppScope.of(context).shell.goPlannerWithFavorites();
                      },
                      icon: const Icon(Icons.auto_awesome),
                      label: Text(context.t('spotFav.plan')),
                    ),
                  );
                }
                final spot = spots[i - 1];
                return SizedBox(
                  height: SpotCard.height,
                  child: SpotCard(
                    spot: spot,
                    heart: SpotFavoriteHeart(controller: _favorites, spot: spot, onToggle: () => _favorites.toggle(spot.id)),
                    onTap: () => SpotDetailScreen.open(context, spotId: spot.id, initial: spot),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _loginNeeded(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(context.t('spotFav.loginNeeded'), style: const TextStyle(color: AppColors.muted)),
        TextButton(
          onPressed: () {
            Navigator.of(context).popUntil((route) => route.isFirst);
            AppScope.of(context).shell.goTab(ShellController.chatTab);
          },
          child: Text(context.t('spotFav.goLogin')),
        ),
      ],
    ),
  );
}
