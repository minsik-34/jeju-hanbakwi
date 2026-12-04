import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../brand.dart';
import '../auth/chat_auth.dart';
import '../controllers/local_controller.dart';
import '../controllers/local_favorites_controller.dart';
import '../local.dart';
import '../models/local.dart';
import '../theme.dart';
import '../widgets/brewery_map_view.dart';
import '../widgets/chip_row.dart';
import '../widgets/spot_image.dart';
import '../widgets/state_views.dart';

/// 내 주제: 제주 술 · 특산품 (탐라아라길 양조장 과제). 웹의 app/local/page.tsx 를 옮겼습니다.
/// 맨 위 안내 → 알기(이달의 꽃 · 제철 특산품) → 찾기(전통주) → 경험하기(양조장)
/// 세 부분이 따로 불러오므로, 한 부분이 실패해도 나머지는 보이고 그 자리에서 다시 시도할 수 있습니다.
class LocalScreen extends StatefulWidget {
  const LocalScreen({super.key, this.month});

  /// 처음 고를 달. 비우면 한국 시간 이번 달(테스트에서 달을 정해 두려고 둡니다).
  final int? month;

  @override
  State<LocalScreen> createState() => _LocalScreenState();
}

class _LocalScreenState extends State<LocalScreen> {
  static final _monthLabels = [for (final m in months) '$m월'];
  static const _budgets = [('small', '3만 원 안쪽'), ('mid', '3~7만 원'), ('big', '7만 원 넘게')];
  static const _recipients = ['부모님', '친구', '동료', '아이'];

  late final LocalController _controller;
  late final LocalFavoritesController _favorites;
  late final ChatAuth _auth;
  final _visitKey = GlobalKey(); // "이 술을 빚는 곳 보기" 를 누르면 양조장 부분으로 내려가려고 둡니다.
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final scope = AppScope.of(context);
    _controller = LocalController(api: scope.api, month: widget.month)..start();
    _favorites = LocalFavoritesController(api: scope.api);
    _auth = scope.auth..addListener(_syncFavorites);
    _syncFavorites();
  }

  // 로그인 · 로그아웃은 주제 상담 화면에서 하므로, 바뀔 때마다 찜을 그 사람 것으로 맞춥니다.
  void _syncFavorites() => _favorites.loadFor(_auth.accessToken);

  /// ♡ 누르기. 로그인 전이면 찜하지 않고 로그인 안내를 띄웁니다.
  void _toggleFavorite(String type, String id) {
    if (_auth.accessToken == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('찜은 로그인한 뒤에 할 수 있어요.'),
          action: SnackBarAction(label: '로그인하러 가기', onPressed: () => AppScope.of(context).shell.goTab(ShellController.chatTab)),
        ),
      );
      return;
    }
    _favorites.toggle(type, id);
  }

  @override
  void dispose() {
    _auth.removeListener(_syncFavorites);
    _favorites.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _showBreweriesOf(String drink) {
    _controller.setDrink(drink);
    // 목록이 바뀐 뒤(다음 그리기)에 양조장 부분 제목이 화면 위쪽에 오도록 내립니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _visitKey.currentContext;
      if (target != null && target.mounted) {
        Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 300));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return SafeArea(
      child: CenteredBody(
        maxWidth: 720,
        child: ListenableBuilder(
          listenable: Listenable.merge([c.all, _favorites]),
          // ListView 대신 한 번에 다 그리는 Column 을 씁니다. 카드가 30장 남짓이라 부담이 없고,
          // ListView 는 화면 밖 아래쪽을 아직 만들지 않아 "양조장 부분으로 내려가기"가 동작하지 않습니다.
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  Brand.localTitle,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                // 기업의 조건: 학습용 표시와 음주 안내를 늘 맨 위에. 글은 서버가 보내 준 그대로 씁니다.
                if (c.notice != null) ...[const SizedBox(height: 16), _Notice(c.notice!)],
                if (_favorites.error != null) ...[
                  const SizedBox(height: 8),
                  Text(_favorites.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 28),
                _heading('알기 — ${c.month}월의 꽃과 제철'),
                ChipRow(
                  labels: _monthLabels,
                  selected: '${c.month}월',
                  onSelect: (label) => c.setMonth(months[_monthLabels.indexOf(label)]),
                ),
                const SizedBox(height: 12),
                _season(c),
                const SizedBox(height: 28),
                _heading('찾기 — 제주 전통주'),
                _drinks(c),
                const SizedBox(height: 28),
                KeyedSubtree(key: _visitKey, child: _heading('경험하기 — 양조장${c.drink.isEmpty ? '' : ' (${c.drink})'}')),
                if (c.drink.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ActionChip(label: const Text('모든 양조장 보기'), onPressed: () => c.setDrink('')),
                    ),
                  ),
                _breweries(c),
                const SizedBox(height: 28),
                _heading('🎁 선물 고르기 — ${c.month}월'),
                _giftHelper(c),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _heading(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(label, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
  );

  Widget _season(LocalController c) {
    final s = c.season;
    if (s.loading) return const LoadingView();
    if (s.error != null) return ErrorView(message: s.error!, onRetry: s.load);
    final data = s.data;
    if (data == null || data.isEmpty) {
      return EmptyView(message: '${c.month}월에 맞는 꽃과 특산품이 없어요', hint: '다른 달을 골라 보세요.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final f in data.flowers) _FlowerCard(f),
        for (final p in data.products)
          _ProductCard(p, favorite: _favorites.isFavorite('product', p.id), onFavorite: () => _toggleFavorite('product', p.id)),
        if (data.products.any((p) => p.imageUrl != null))
          const Text('사진은 그 지역에서 찍은 것이 아니라 같은 종류의 예시 사진입니다.', style: TextStyle(fontSize: 12, color: AppColors.muted)),
      ],
    );
  }

  Widget _drinks(LocalController c) {
    final d = c.drinks;
    if (d.loading) return const LoadingView();
    if (d.error != null) return ErrorView(message: d.error!, onRetry: d.load);
    final items = d.data?.items ?? const <Drink>[];
    if (items.isEmpty) return const EmptyView(message: '아직 소개할 술이 없어요');
    return Column(
      children: [
        for (final drink in items)
          _DrinkCard(
            drink,
            onBreweries: () => _showBreweriesOf(drink.name),
            favorite: _favorites.isFavorite('drink', drink.id),
            onFavorite: () => _toggleFavorite('drink', drink.id),
          ),
      ],
    );
  }

  Widget _breweries(LocalController c) {
    final b = c.breweries;
    if (b.loading) return const LoadingView();
    if (b.error != null) return ErrorView(message: b.error!, onRetry: b.load);
    final items = c.visibleBreweries;
    if (items.isEmpty) {
      return EmptyView(message: c.drink.isEmpty ? '양조장 정보가 없어요' : '${c.drink}을(를) 빚는 곳을 찾지 못했어요');
    }
    return Column(
      children: [
        // 지도는 모든 양조장을 그리고, 고른 술을 빚는 곳으로 옮겨 갑니다.
        SizedBox(height: 260, child: BreweryMapView(pins: breweryPins(b.data?.items ?? const [], c.drink))),
        const SizedBox(height: 12),
        for (final brewery in items) _BreweryCard(brewery),
      ],
    );
  }

  /// 선물 고르기 — 예산 · 받는 사람 · 술 포함을 고르면 서버가 DB 의 제철 특산품 · 술로 조합을 골라 줍니다.
  Widget _giftHelper(LocalController c) {
    final g = c.gift;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final (value, label) in _budgets)
              ChoiceChip(label: Text(label), selected: c.giftBudget == value, onSelected: (_) => c.setGift(budget: value)),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final r in _recipients)
              ChoiceChip(label: Text(r), selected: c.giftRecipient == r, onSelected: (_) => c.setGift(recipient: r)),
          ],
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: c.giftDrink,
          onChanged: (on) => c.setGift(drink: on ?? false),
          title: const Text('전통주도 함께 (만 19세 이상에게만)', style: TextStyle(fontSize: 14)),
        ),
        if (g.loading)
          const LoadingView()
        else if (g.error != null)
          ErrorView(message: g.error!, onRetry: g.load)
        else if (g.data != null) ...[
          if (g.data!.items.isEmpty)
            const EmptyView(message: '고를 수 있는 선물이 없어요', hint: '다른 달을 골라 보세요.')
          else
            for (final item in g.data!.items)
              _InfoCard(
                children: [
                  Text('${item.isDrink ? '🍶 전통주' : '🎁 특산품'} · ${item.kind}', style: _muted),
                  Text(item.name, style: _bold),
                  Text(item.reason, style: _muted),
                ],
              ),
          Text(g.data!.note, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        ],
      ],
    );
  }
}

/// 맨 위 학습용 · 음주 안내 상자(주황 테두리).
class _Notice extends StatelessWidget {
  const _Notice(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.primary),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(height: 1.5))),
        ],
      ),
    );
  }
}

/// 카드 한 장의 틀: 테두리 · 둥근 모서리 · 안쪽 여백 · 아래 간격.
class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.children, this.top});
  final List<Widget> children;

  /// 여백 없이 카드 맨 위에 붙일 것(특산품 사진). 카드 모서리에 맞춰 잘립니다(cardTheme 의 clipBehavior).
  final Widget? top;

  @override
  Widget build(BuildContext context) {
    final body = Padding(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6, children: children),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: top == null ? body : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [top!, body]),
      ),
    );
  }
}

const _bold = TextStyle(fontWeight: FontWeight.w700, fontSize: 16);
const _muted = TextStyle(color: AppColors.muted, fontSize: 13);
const _body = TextStyle(fontSize: 14, height: 1.5);

class _FlowerCard extends StatelessWidget {
  const _FlowerCard(this.flower);
  final Flower flower;

  @override
  Widget build(BuildContext context) => _InfoCard(
    children: [
      Text('🌼 ${flower.name}', style: _bold),
      Text('피는 달 ${formatMonths(flower.months)}', style: _muted),
      Text(flower.story, style: _body),
    ],
  );
}

/// 카드 오른쪽 위의 ♡. 찜했으면 꽉 찬 하트.
class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.name, required this.favorite, required this.onPressed});
  final String name;
  final bool favorite;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    visualDensity: VisualDensity.compact,
    tooltip: favorite ? '$name 찜 빼기' : '$name 찜하기',
    onPressed: onPressed,
    icon: Icon(favorite ? Icons.favorite : Icons.favorite_border, color: AppColors.primary),
  );
}

class _ProductCard extends StatelessWidget {
  const _ProductCard(this.product, {required this.favorite, required this.onFavorite});
  final Product product;
  final bool favorite;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    final credit = product.imageCredit?.trim() ?? '';
    return _InfoCard(
      // 사진은 카드 위쪽 끝까지 붙여 보여 줍니다(웹과 같은 모양).
      top: product.imageUrl == null ? null : NetworkPhoto(url: product.imageUrl, height: 180),
      children: [
        Row(
          children: [
            Expanded(child: Text('${product.kind} · ${product.area}', style: _muted)),
            Text(formatMonths(product.months), style: _muted),
          ],
        ),
        Row(
          children: [
            Expanded(child: Text(product.name, style: _bold)),
            _FavoriteButton(name: product.name, favorite: favorite, onPressed: onFavorite),
          ],
        ),
        Text(product.note, style: _muted),
        // 사진이 있을 때만 출처를 밝힙니다.
        if (product.imageUrl != null && credit.isNotEmpty)
          Text('사진: $credit', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      ],
    );
  }
}

class _DrinkCard extends StatelessWidget {
  const _DrinkCard(this.drink, {required this.onBreweries, required this.favorite, required this.onFavorite});
  final Drink drink;
  final VoidCallback onBreweries;
  final bool favorite;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) => _InfoCard(
    children: [
      Row(
        children: [
          Expanded(child: Text(drink.name, style: _bold)),
          Text(drink.kind, style: _muted),
          _FavoriteButton(name: drink.name, favorite: favorite, onPressed: onFavorite),
        ],
      ),
      Text(drink.story, style: _body),
      Text('맛: ${drink.taste}', style: _muted),
      Text('어울리는 음식: ${drink.pairing.join(', ')}', style: _muted),
      TextButton(
        style: TextButton.styleFrom(foregroundColor: AppColors.secondary, padding: EdgeInsets.zero),
        onPressed: onBreweries,
        child: const Text('이 술을 빚는 곳 보기 →', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
    ],
  );
}

class _BreweryCard extends StatelessWidget {
  const _BreweryCard(this.brewery);
  final Brewery brewery;

  @override
  Widget build(BuildContext context) => _InfoCard(
    children: [
      Text(brewery.name, style: _bold),
      Row(
        children: [
          const Icon(Icons.place_outlined, size: 16, color: AppColors.muted),
          const SizedBox(width: 4),
          // 위치는 대략이라 동네 이름까지만 보여 줍니다.
          Expanded(child: Text('${brewery.area} ${brewery.town} (대략의 위치)', style: _muted)),
        ],
      ),
      Text(brewery.drinks.join(' · '), style: _body),
      if (brewery.note.isNotEmpty) Text(brewery.note, style: _muted),
    ],
  );
}
