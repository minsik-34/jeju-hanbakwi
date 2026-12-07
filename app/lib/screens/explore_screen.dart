import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/i18n.dart';
import '../controllers/explore_controller.dart';
import '../models/spot.dart';
import '../spots.dart';
import '../theme.dart';
import '../widgets/chip_row.dart';
import '../widgets/spot_card.dart';
import '../widgets/spot_favorites_host.dart';
import '../widgets/spot_map_view.dart';
import '../widgets/state_views.dart';
import 'spot_detail_screen.dart';

/// 탐색: 제목 → 검색바 → 테마 칩 → "총 N곳" + 카드 그리드 (웹의 app/explore/page.tsx)
/// 검색 조건과 목록은 [ExploreController] 가 들고 있고, 이 화면은 그리기만 합니다.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> with SpotFavoritesHost {
  final _search = TextEditingController();
  late final ExploreController _controller;
  late final ShellController _shell;
  ExploreRequest? _lastRequest;
  bool _started = false;
  bool _showMap = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // AppScope 는 initState 에서 못 꺼내므로, 처음 한 번만 여기서 준비합니다.
    startSpotFavorites();
    if (_started) return;
    _started = true;
    final scope = AppScope.of(context);
    _controller = ExploreController(api: scope.api)..load();
    _shell = scope.shell..addListener(_onShellChanged);
  }

  @override
  void dispose() {
    _shell.removeListener(_onShellChanged);
    disposeSpotFavorites();
    _controller.dispose();
    _search.dispose();
    super.dispose();
  }

  /// 홈 · 상세에서 "이 조건으로 찾아 줘" 하고 보낸 요청이 오면 조건을 바꿉니다.
  void _onShellChanged() {
    final request = _shell.exploreRequest;
    if (request == null || identical(request, _lastRequest)) return;
    _lastRequest = request;
    _search.text = request.q;
    _controller.apply(q: request.q, theme: request.theme);
  }

  void _openDetail(Spot spot) => SpotDetailScreen.open(context, spotId: spot.id, initial: spot);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: CenteredBody(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(),
              Expanded(child: _body()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final c = _controller;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.t('explore.title'), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          SearchPill(controller: _search, hint: context.t('home.searchHint'), onSubmitted: c.search),
          const SizedBox(height: 12),
          ChipRow(labels: themes, display: context.tx, selected: c.theme, onSelect: c.toggleTheme),
        ],
      ),
    );
  }

  /// 목록 맨 아래 "더 보기". 끝이면 아무것도 그리지 않고, 실패하면 안내 글을 보여 줍니다.
  Widget _moreButton() {
    final c = _controller;
    if (!c.hasMore && c.moreError == null) return const SizedBox(height: 8);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        children: [
          if (c.moreError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(context.tx(c.moreError!), style: const TextStyle(color: AppColors.muted), textAlign: TextAlign.center),
            ),
          if (c.hasMore)
            OutlinedButton(
              onPressed: c.loadingMore ? null : c.loadMore,
              child: Text(context.t(c.loadingMore ? 'explore.loadingMore' : 'explore.more')),
            ),
        ],
      ),
    );
  }

  Widget _body() {
    final c = _controller;
    if (c.loading) return const LoadingView();
    if (c.error != null) return ErrorView(message: c.error!, onRetry: c.load);
    final spots = c.visible;
    if (spots.isEmpty) return EmptyView(message: context.t('explore.empty'), hint: context.t('explore.emptyHint'));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.t('explore.total', params: {'n': c.total}),
                  style: const TextStyle(color: AppColors.muted),
                ),
              ),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: false, label: Text(context.t('explore.list')), icon: const Icon(Icons.list)),
                  ButtonSegment(value: true, label: Text(context.t('explore.map')), icon: const Icon(Icons.map_outlined)),
                ],
                selected: {_showMap},
                onSelectionChanged: (selection) {
                  setState(() => _showMap = selection.single);
                  c.setMapMode(_showMap); // 지도는 조건에 맞는 곳을 모두, 목록은 첫 쪽부터
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: _showMap
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: SpotMapView(
                    key: ValueKey(spots.map((spot) => spot.id).join(',')),
                    spots: spots,
                    onSpotTap: _openDetail,
                  ),
                )
              : RefreshIndicator(
                  onRefresh: c.load,
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        // 가로 폭에 맞춰 열 수가 저절로 정해집니다(휴대폰 1열, 태블릿 · 크롬 2~4열).
                        sliver: SliverGrid.builder(
                          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 420,
                            mainAxisExtent: SpotCard.height,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: spots.length,
                          itemBuilder: (context, i) => SpotCard(spot: spots[i], onTap: () => _openDetail(spots[i]), heart: favoriteHeart(spots[i])),
                        ),
                      ),
                      SliverToBoxAdapter(child: _moreButton()),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}
