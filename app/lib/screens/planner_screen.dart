import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../auth/chat_auth.dart';
import '../controllers/planner_controller.dart';
import '../controllers/spot_favorites_controller.dart';
import '../controllers/trips_controller.dart';
import '../i18n/i18n.dart';
import '../models/plan.dart';
import '../models/spot.dart';
import '../theme.dart';
import '../trips.dart';
import '../widgets/itinerary_view.dart';
import '../widgets/state_views.dart';
import 'spot_detail_screen.dart';
import 'trips_screen.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  // 값은 서버로 보내는 한국어 그대로, 화면에 보이는 이름만 번역합니다.
  static const _companions = [
    ('혼자', 'planner.companionAlone'),
    ('친구', 'planner.companionFriends'),
    ('연인', 'planner.companionCouple'),
    ('아이와', 'planner.companionKids'),
    ('부모님', 'planner.companionParents'),
  ];
  // 내 주제(술 · 특산품)를 일정에 넣는 선택 칸. 서버가 DB 의 양조장 · 시장만 넣습니다.
  static const _includes = [
    ('brewery', 'planner.incBrewery'),
    ('season', 'planner.incSeason'),
  ];
  static const _examples = ['planner.ex1', 'planner.ex2', 'planner.ex3'];

  final _message = TextEditingController();
  late final PlannerController _controller;
  int _days = 2;
  String _companion = '';
  DateTime? _startDate;
  final Set<String> _include = {};
  // 찜한 곳 안에서만 짜기. 찜한 곳 화면의 버튼으로 넘어오면 켜진 채 시작합니다.
  bool _onlyFavorites = false;
  late final SpotFavoritesController _favorites;
  // 일정 저장용. 목록은 "내 일정" 화면이 따로 불러오므로 여기서는 불러오지 않습니다.
  late final TripsController _trips;
  late final ChatAuth _auth;
  late final ShellController _shell;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final scope = AppScope.of(context);
    _controller = PlannerController(api: scope.api);
    _favorites = SpotFavoritesController(api: scope.api);
    _trips = TripsController(api: scope.api);
    _auth = scope.auth..addListener(_syncFavorites);
    _shell = scope.shell..addListener(_takeFavoritesFlag);
    _syncFavorites();
    _takeFavoritesFlag();
  }

  void _syncFavorites() {
    _favorites.loadFor(_auth.accessToken);
    _trips.loadFor(_auth.accessToken, fetch: false);
  }

  /// 찜한 곳 화면의 "일정 짜기" 로 넘어왔으면 칩을 켜고 표시를 지웁니다.
  void _takeFavoritesFlag() {
    if (!_shell.planWithFavorites) return;
    _shell.planWithFavorites = false;
    if (mounted) {
      setState(() => _onlyFavorites = true);
    } else {
      _onlyFavorites = true;
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_syncFavorites);
    _shell.removeListener(_takeFavoritesFlag);
    _favorites.dispose();
    _trips.dispose();
    _controller.dispose();
    _message.dispose();
    super.dispose();
  }

  /// "♡ 찜한 N곳 안에서만 짜기" 칩. 로그인했고 찜이 있을 때만 보이고, 아니면 켜 둔 경우에 한해 이유를 알려 줍니다.
  Widget _favoritesChip() {
    return ListenableBuilder(
      listenable: _favorites,
      builder: (context, _) {
        if (_auth.accessToken == null) {
          return _onlyFavorites ? _note(context.t('spotFav.onlyFavLogin')) : const SizedBox.shrink();
        }
        if (_favorites.loading) return const SizedBox.shrink();
        if (_favorites.spots.isEmpty) {
          return _onlyFavorites ? _note(context.t('spotFav.onlyFavEmpty')) : const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FilterChip(
              label: Text(context.t('spotFav.onlyFav', params: {'n': '${_favorites.spots.length}'})),
              selected: _onlyFavorites,
              onSelected: (on) => setState(() => _onlyFavorites = on),
            ),
          ),
        );
      },
    );
  }

  Widget _note(String text) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(text, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
  );

  Future<void> _submit() {
    _trips.resetSaved(); // 새 일정이면 저장 버튼을 다시 보여 줍니다.
    return _controller.createPlan(
    message: _message.text.trim(),
    days: _days,
    companions: _companion.isEmpty ? null : _companion,
    startDate: _startDate,
    include: _include.toList(),
    spotIds: _onlyFavorites ? [for (final s in _favorites.spots.take(30)) s.id] : const [],
    lang: context.lang,
  );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: CenteredBody(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            children: [
              _intro(),
              const SizedBox(height: 16),
              _requestForm(),
              if (_controller.loading) ...[
                const SizedBox(height: 12),
                LoadingView(message: context.t('planner.loading')),
              ],
              if (_controller.error != null) ...[
                const SizedBox(height: 12),
                ErrorView(
                  message: context.tx(_controller.error!),
                  onRetry: _submit,
                ),
              ],
              if (_controller.result case final result?) ...[
                const SizedBox(height: 20),
                _planResult(result),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _intro() => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: AppDecorations.heroGradient,
      borderRadius: BorderRadius.circular(AppRadius.card),
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.auto_awesome, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(
              context.t('planner.guide'),
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          context.t('planner.title'),
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          context.t('planner.intro'),
          style: const TextStyle(color: AppColors.muted, height: 1.5),
        ),
      ],
    ),
  );

  Widget _requestForm() => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _message,
            minLines: 3,
            maxLines: 5,
            maxLength: 500,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: context.t('planner.msgLabel'),
              hintText: context.t('planner.msgHint'),
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.t('planner.daysQ'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (var day = 1; day <= 3; day++)
                ChoiceChip(
                  label: Text(context.t('planner.daysN', params: {'day': day})),
                  selected: _days == day,
                  onSelected: (_) => setState(() => _days = day),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            context.t('planner.withWho'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (companion, labelKey) in _companions)
                ChoiceChip(
                  label: Text(context.t(labelKey)),
                  selected: _companion == companion,
                  onSelected: (_) => setState(
                    () => _companion = _companion == companion ? '' : companion,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            context.t('planner.includeQ'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (value, labelKey) in _includes)
                FilterChip(
                  label: Text(context.t(labelKey)),
                  selected: _include.contains(value),
                  onSelected: (on) => setState(
                    () => on ? _include.add(value) : _include.remove(value),
                  ),
                ),
            ],
          ),
          if (_include.contains('brewery'))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                context.t('planner.breweryNote'),
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
          if (_auth.configured) _favoritesChip(),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _chooseDate,
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(
              _startDate == null
                  ? context.t('planner.pickDate')
                  : _formatDate(_startDate!),
            ),
          ),
          if (_startDate != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(() => _startDate = null),
                child: Text(context.t('planner.clearDate')),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _controller.loading || _message.text.trim().isEmpty
                ? null
                : _submit,
            icon: const Icon(Icons.auto_awesome),
            label: Text(
              context.t(
                _controller.loading ? 'planner.submitting' : 'planner.submit',
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            context.t('planner.exampleHint'),
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final exampleKey in _examples)
                ActionChip(
                  label: Text(context.t(exampleKey)),
                  onPressed: () =>
                      setState(() => _message.text = context.t(exampleKey)),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  Future<void> _chooseDate() async {
    final today = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _startDate ?? today,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 2),
    );
    if (date != null && mounted) setState(() => _startDate = date);
  }

  Widget _planResult(PlanResult result) {
    final spotsById = {for (final spot in result.sources) spot.id: spot};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.t('planner.result'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text(
                        context.t(
                          result.mode == 'ai'
                              ? 'planner.modeAi'
                              : 'planner.modeSimple',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(result.answer, style: const TextStyle(height: 1.5)),
              ],
            ),
          ),
        ),
        for (final day in result.itinerary) ...[
          const SizedBox(height: 12),
          ItineraryDayCard(day: day, spotsById: spotsById, onOpenSpot: _openSpot),
        ],
        const SizedBox(height: 12),
        _saveTrip(result),
      ],
    );
  }

  String _formatDate(DateTime date) => context.t(
    'planner.date',
    params: {'year': date.year, 'month': date.month, 'day': date.day},
  );

  void _openSpot(int spotId, Spot? spot) => SpotDetailScreen.open(context, spotId: spotId, initial: spot);

  /// "이 일정 저장": 로그인했으면 저장 버튼(저장 뒤엔 "내 일정 보기"), 아니면 로그인 안내.
  Widget _saveTrip(PlanResult result) {
    if (!_auth.configured || !canSaveTrip(result.itinerary)) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: Listenable.merge([_auth, _trips]),
      builder: (context, _) {
        if (_auth.accessToken == null) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(context.t('trips.loginToSave'), style: const TextStyle(color: AppColors.muted)),
                  TextButton(onPressed: () => _shell.goTab(ShellController.chatTab), child: Text(context.t('trips.goLogin'))),
                ],
              ),
            ),
          );
        }
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                if (_trips.savedId == null)
                  FilledButton.icon(
                    onPressed: _trips.busy
                        ? null
                        : () => _trips.save(
                            tripTitle(_message.text, context.t('trips.fallbackTitle', params: {'days': result.itinerary.length})),
                            result.itinerary,
                          ),
                    icon: const Icon(Icons.bookmark_add_outlined),
                    label: Text(context.t(_trips.busy ? 'trips.saving' : 'trips.save')),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: () => TripsScreen.open(context),
                    icon: const Icon(Icons.bookmark_outlined),
                    label: Text(context.t('trips.goList')),
                  ),
                if (_trips.notice != null) Text(context.tx(_trips.notice!), style: const TextStyle(color: AppColors.secondary)),
                if (_trips.error != null) Text(context.tx(_trips.error!), style: const TextStyle(color: AppColors.primaryDark)),
              ],
            ),
          ),
        );
      },
    );
  }
}
