import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/i18n.dart';
import '../controllers/loader.dart';
import '../local.dart' as local;
import '../models/local.dart';
import '../models/spot.dart';
import '../spots.dart';
import '../theme.dart';
import '../widgets/chip_row.dart';
import '../widgets/spot_card.dart';
import '../widgets/spot_favorites_host.dart';
import '../widgets/state_views.dart';
import 'spot_detail_screen.dart';

/// 홈: 인사 + 검색바 → 테마 칩 → "지금 가기 좋은 곳" (웹의 app/page.tsx 와 같은 순서)
/// 인사 · 검색 · 테마는 서버 없이도 보이고, 추천 목록 자리만 불러오는 중 · 오류를 보여 줍니다.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  /// 추천으로 보여 줄 개수(웹과 같음).
  static const recommendCount = 6;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SpotFavoritesHost {
  final _search = TextEditingController();
  late final Loader<List<Spot>> _spots;
  late final Loader<Season> _season;
  // 이달의 추천 술용. 덤 정보라서 불러오는 중 · 오류 · 없음이면 그 부분만 숨깁니다.
  late final Loader<ProductList> _products;
  late final Loader<DrinkList> _drinks;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // AppScope 는 initState 에서 못 꺼내므로, 처음 한 번만 여기서 불러옵니다.
    startSpotFavorites();
    if (_started) return;
    _started = true;
    final api = AppScope.of(context).api;
    // 서버가 주제 장소를 먼저 주므로 첫 몇 곳만 받습니다.
    _spots = Loader(() async => (await api.getSpotPage(limit: HomeScreen.recommendCount)).items)..load();
    _season = Loader(() => api.getSeason(local.currentMonth()))..load();
    _products = Loader(api.getProducts)..load();
    _drinks = Loader(api.getDrinks)..load();
  }

  Future<void> _refresh() => Future.wait([_spots.load(), _season.load(), _products.load(), _drinks.load()]);

  @override
  void dispose() {
    disposeSpotFavorites();
    _spots.dispose();
    _season.dispose();
    _products.dispose();
    _drinks.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shell = AppScope.of(context).shell;
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: CenteredBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
            children: [
              _hero(shell),
              const SizedBox(height: 28),
              _plannerLink(shell),
              const SizedBox(height: 24),
              Text(
                context.t('home.themeTitle'),
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ChipRow(
                labels: themes,
                display: context.tx,
                onSelect: (theme) => shell.goExplore(theme: theme),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.t('home.nowTitle'),
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => shell.goExplore(),
                    child: Text(context.t('home.viewAll')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ListenableBuilder(
                listenable: _spots,
                builder: (context, _) => _recommended(),
              ),
              const SizedBox(height: 28),
              ListenableBuilder(
                listenable: _season,
                builder: (context, _) => _seasonal(shell),
              ),
              ListenableBuilder(
                listenable: Listenable.merge([_products, _drinks]),
                builder: (context, _) => _pairs(shell),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero(ShellController shell) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        gradient: AppDecorations.heroGradient,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.12),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.place_outlined,
                  size: 15,
                  color: AppColors.primaryDark,
                ),
                SizedBox(width: 4),
                Text(
                  'JEJU ISLAND GUIDE',
                  style: TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.t('home.tagline'),
                      style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // 인사말은 한 줄로: 폭이 좁은 휴대폰이면 글자를 줄여서 맞춥니다(웹과 같음).
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        context.t('home.greeting'),
                        maxLines: 1,
                        style: text.headlineSmall?.copyWith(
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.7),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.12),
                  ),
                ),
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(Icons.near_me_outlined, color: AppColors.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.t('home.heroDesc'),
            style: const TextStyle(
              color: AppColors.muted,
              height: 1.45,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 18),
          SearchPill(
            controller: _search,
            hint: context.t('home.searchHint'),
            onSubmitted: (q) => shell.goExplore(q: q),
          ),
        ],
      ),
    );
  }

  Widget _plannerLink(ShellController shell) => Card(
    elevation: 0,
    child: InkWell(
      borderRadius: BorderRadius.circular(AppRadius.card),
      onTap: () => shell.goTab(ShellController.plannerTab),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome, color: AppColors.primary),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.t('home.plannerTitle'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.t('home.plannerDesc'),
                    style: const TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_rounded, color: AppColors.primary),
          ],
        ),
      ),
    ),
  );

  Widget _recommended() {
    if (_spots.loading) return const LoadingView();
    if (_spots.error != null) {
      return ErrorView(message: _spots.error!, onRetry: _spots.load);
    }
    final spots = (_spots.data ?? const <Spot>[])
        .take(HomeScreen.recommendCount)
        .toList();
    if (spots.isEmpty) return EmptyView(message: context.t('home.noSpots'));
    return SizedBox(
      height: SpotCard.height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: spots.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) => SizedBox(
          width: 250,
          child: SpotCard(
            spot: spots[i],
            heart: favoriteHeart(spots[i]),
            onTap: () => SpotDetailScreen.open(
              context,
              spotId: spots[i].id,
              initial: spots[i],
            ),
          ),
        ),
      ),
    );
  }

  /// 이달의 추천 술: 제철 특산품과 어울리는 술 최대 3개. 누르면 술 · 특산품 탭으로 갑니다.
  Widget _pairs(ShellController shell) {
    final month = local.currentMonth();
    final pairs = local.bestPairs(
      _products.data?.items ?? const [],
      _drinks.data?.items ?? const [],
      month,
      limit: 3,
    );
    if (pairs.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.t('home.pairTitle', params: {'month': month}),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(context.t('home.pairDesc'), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 8),
          for (final pair in pairs)
            Card(
              child: ListTile(
                onTap: () => shell.goTab(ShellController.localTab),
                title: Text(pair.drink.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(context.t('home.pairWith', params: {'food': pair.food, 'product': pair.product.name})),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
        ],
      ),
    );
  }

  Widget _seasonal(ShellController shell) {
    final text = Theme.of(context).textTheme;
    final season = _season.data;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.22)),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.t('home.seasonTitle', params: {'month': local.currentMonth()}),
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.t('home.seasonDesc'),
                      style: const TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => shell.goTab(ShellController.localTab),
                child: Text(context.t('home.more')),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_season.loading)
            LoadingView(message: context.t('home.seasonLoading'))
          else if (_season.error != null)
            ErrorView(message: _season.error!, onRetry: _season.load)
          else if (season == null || season.isEmpty)
            EmptyView(message: context.t('home.seasonEmpty'))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final flower in season.flowers.take(2))
                  _SeasonTile(
                    label: context.t('home.flowerLabel'),
                    name: flower.name,
                    detail: flower.story,
                  ),
                for (final product in season.products.take(2))
                  _SeasonTile(
                    label: context.t('home.productLabel', params: {'area': context.tx(product.area)}),
                    name: product.name,
                    detail: product.note,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _SeasonTile extends StatelessWidget {
  const _SeasonTile({
    required this.label,
    required this.name,
    required this.detail,
  });

  final String label;
  final String name;
  final String detail;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 250,
    child: Card(
      margin: EdgeInsets.zero,
      color: AppColors.surface,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppColors.secondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              detail,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );
}
