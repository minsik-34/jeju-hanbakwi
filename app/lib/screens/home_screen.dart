import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../brand.dart';
import '../controllers/loader.dart';
import '../local.dart' as local;
import '../models/local.dart';
import '../models/spot.dart';
import '../spots.dart';
import '../theme.dart';
import '../widgets/chip_row.dart';
import '../widgets/spot_card.dart';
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

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  late final Loader<List<Spot>> _spots;
  late final Loader<Season> _season;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // AppScope 는 initState 에서 못 꺼내므로, 처음 한 번만 여기서 불러옵니다.
    if (_started) return;
    _started = true;
    final api = AppScope.of(context).api;
    _spots = Loader(api.getSpots)..load();
    _season = Loader(() => api.getSeason(local.currentMonth()))..load();
  }

  Future<void> _refresh() => Future.wait([_spots.load(), _season.load()]);

  @override
  void dispose() {
    _spots.dispose();
    _season.dispose();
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
                '테마로 찾기',
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ChipRow(
                labels: themes,
                onSelect: (theme) => shell.goExplore(theme: theme),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '지금 가기 좋은 곳',
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => shell.goExplore(),
                    child: const Text('전체 보기'),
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
                      Brand.tagline,
                      style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      Brand.greeting,
                      style: text.headlineSmall?.copyWith(
                        height: 1.2,
                        fontWeight: FontWeight.w800,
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
          const Text(
            '오늘의 날씨부터 숨은 명소까지, 내 취향에 맞는 제주를 찾아보세요.',
            style: TextStyle(
              color: AppColors.muted,
              height: 1.45,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 18),
          SearchPill(
            controller: _search,
            hint: Brand.searchHint,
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
                    'AI에게 일정 맡기기',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '여행 스타일에 맞는 코스를 만들어 드려요',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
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
    if (spots.isEmpty) return const EmptyView(message: '아직 보여 드릴 곳이 없어요');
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
                      '${local.currentMonth()}월의 제주 발견',
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '이번 달에 만나는 꽃과 제철 특산품',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => shell.goTab(ShellController.localTab),
                child: const Text('더 보기'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_season.loading)
            const LoadingView(message: '이번 달의 제주를 살펴보는 중이에요...')
          else if (_season.error != null)
            ErrorView(message: _season.error!, onRetry: _season.load)
          else if (season == null || season.isEmpty)
            const EmptyView(message: '이번 달에 소개할 계절 자료가 아직 없어요')
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final flower in season.flowers.take(2))
                  _SeasonTile(
                    label: '이번 달의 꽃',
                    name: flower.name,
                    detail: flower.story,
                  ),
                for (final product in season.products.take(2))
                  _SeasonTile(
                    label: '제철 특산품 · ${product.area}',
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
