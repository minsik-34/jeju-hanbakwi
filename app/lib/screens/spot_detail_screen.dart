import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../auth/chat_auth.dart';
import '../controllers/loader.dart';
import '../controllers/spot_favorites_controller.dart';
import '../i18n/i18n.dart';
import '../models/spot.dart';
import '../theme.dart';
import '../widgets/reviews_section.dart';
import '../widgets/spot_card.dart';
import '../widgets/spot_image.dart';
import '../widgets/state_views.dart';

/// 관광지 상세 화면. 다른 화면에서는 [SpotDetailScreen.open] 으로 엽니다.
/// 큰 사진 → 분류 · 지역 · 실내/실외 → 이름 → 한 줄 소개 → 태그 → 소개 글 → 주소 (웹의 app/spots/[id]/page.tsx)
class SpotDetailScreen extends StatefulWidget {
  /// [initial] 이 있으면 서버를 기다리지 않고 바로 보여 주고(목록에서 넘어온 경우), 없으면 서버에서 불러옵니다.
  const SpotDetailScreen({super.key, required this.spotId, this.initial});
  final int spotId;
  final Spot? initial;

  /// 상세 화면을 엽니다. 화면 이동 코드가 여기 한 곳에만 있게 합니다.
  static Future<void> open(BuildContext context, {required int spotId, Spot? initial}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SpotDetailScreen(spotId: spotId, initial: initial),
      ),
    );
  }

  @override
  State<SpotDetailScreen> createState() => _SpotDetailScreenState();
}

class _SpotDetailScreenState extends State<SpotDetailScreen> {
  // 받은 결과가 null 이면 "없는 번호"(서버 404). 서버가 꺼졌을 때는 error 에 글이 들어옵니다.
  Loader<Spot?>? _spot;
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
    // 로그인 · 로그아웃은 주제 상담 화면에서 하므로, 바뀔 때마다 찜을 그 사람 것으로 맞춥니다.
    _auth = scope.auth..addListener(_syncFavorites);
    _syncFavorites();
    if (widget.initial == null) {
      final api = scope.api;
      _spot = Loader(() => api.getSpot(widget.spotId))..load();
    }
  }

  void _syncFavorites() => _favorites.loadFor(_auth.accessToken);

  /// 로그인하지 않고 ♡ 를 누르면 찜하지 않고 로그인 안내를 보여 줍니다(로컬 화면의 ♡ 와 같음).
  void _toggleFavorite() {
    if (_auth.accessToken == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.t('spotFav.loginNeeded')),
          action: SnackBarAction(
            label: context.t('spotFav.goLogin'),
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
              AppScope.of(context).shell.goTab(ShellController.chatTab);
            },
          ),
        ),
      );
      return;
    }
    _favorites.toggle(widget.spotId);
  }

  @override
  void dispose() {
    _auth.removeListener(_syncFavorites);
    _favorites.dispose();
    _spot?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final initial = widget.initial;
    final loader = _spot;
    return Scaffold(
      appBar: AppBar(
        actions: [
          // 로그인 설정이 없는 환경(configured 가 false)에서는 ♡ 를 숨깁니다.
          if (_auth.configured)
            ListenableBuilder(
              listenable: _favorites,
              builder: (context, _) {
                final on = _favorites.isFavorite(widget.spotId);
                final name = initial?.title ?? loader?.data?.title ?? '';
                return IconButton(
                  tooltip: context.t(on ? 'spotFav.remove' : 'spotFav.add', params: {'name': name}),
                  icon: Icon(on ? Icons.favorite : Icons.favorite_border, color: AppColors.primary),
                  onPressed: _toggleFavorite,
                );
              },
            ),
        ],
      ),
      body: initial != null
          ? _content(initial)
          : ListenableBuilder(
              listenable: loader!,
              builder: (context, _) {
                if (loader.loading) return const LoadingView();
                if (loader.error != null) return ErrorView(message: loader.error!, onRetry: loader.load);
                final spot = loader.data;
                if (spot == null) {
                  return EmptyView(message: context.t('explore.notFound'), hint: context.t('explore.notFoundHint'));
                }
                return _content(spot);
              },
            ),
    );
  }

  /// 태그를 누르면 상세를 닫고 탐색 탭에서 그 테마로 찾습니다(웹의 태그 링크와 같음).
  void _searchTheme(String tag) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    AppScope.of(context).shell.goExplore(theme: tag);
  }

  Widget _content(Spot spot) {
    final text = Theme.of(context).textTheme;
    return CenteredBody(
      maxWidth: 760,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: SpotImage(spot: spot, height: 240, iconSize: 64),
          ),
          // 공개 라이선스 사진은 출처를 밝혀야 쓸 수 있어요(docs/api.md). 사진이 없으면 밝힐 출처도 없습니다.
          if (spot.imageUrl != null && (spot.imageCredit?.trim().isNotEmpty ?? false))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                context.t('explore.photoCredit', params: {'credit': spot.imageCredit!.trim()}),
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text('${context.tx(spot.category)} · ${context.tx(spot.area)}', style: const TextStyle(color: AppColors.muted)),
              const SizedBox(width: 8),
              IndoorBadge(indoor: spot.indoor),
            ],
          ),
          const SizedBox(height: 8),
          Text(spot.title, style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(spot.oneLiner, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
          if (spot.themeTags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in spot.themeTags)
                  ActionChip(
                    label: Text('#${context.tx(tag)}'),
                    labelStyle: const TextStyle(fontFamily: 'Pretendard', fontSize: 13, color: AppColors.secondary),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _searchTheme(tag),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          if (spot.overview.isNotEmpty) Text(spot.overview, style: const TextStyle(height: 1.6)),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.place_outlined, size: 20, color: AppColors.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(spot.address, style: const TextStyle(color: AppColors.muted)),
              ),
            ],
          ),
          ReviewsSection(spotId: spot.id),
        ],
      ),
    );
  }
}
