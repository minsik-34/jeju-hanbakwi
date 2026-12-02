import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../brand.dart';
import '../controllers/loader.dart';
import '../models/spot.dart';
import '../spots.dart';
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
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // AppScope 는 initState 에서 못 꺼내므로, 처음 한 번만 여기서 불러옵니다.
    if (_started) return;
    _started = true;
    _spots = Loader(AppScope.of(context).api.getSpots)..load();
  }

  @override
  void dispose() {
    _spots.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shell = AppScope.of(context).shell;
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _spots.load,
        child: CenteredBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
            children: [
              Text(Brand.greeting, style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              SearchPill(
                controller: _search,
                hint: Brand.searchHint,
                onSubmitted: (q) => shell.goExplore(q: q),
              ),
              const SizedBox(height: 28),
              Text('테마로 찾기', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              ChipRow(
                labels: themes,
                onSelect: (theme) => shell.goExplore(theme: theme),
              ),
              const SizedBox(height: 28),
              Text('지금 가기 좋은 곳', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              ListenableBuilder(listenable: _spots, builder: (context, _) => _recommended()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _recommended() {
    if (_spots.loading) return const LoadingView();
    if (_spots.error != null) return ErrorView(message: _spots.error!, onRetry: _spots.load);
    final spots = (_spots.data ?? const <Spot>[]).take(HomeScreen.recommendCount).toList();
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
            onTap: () => SpotDetailScreen.open(context, spotId: spots[i].id, initial: spots[i]),
          ),
        ),
      ),
    );
  }
}
