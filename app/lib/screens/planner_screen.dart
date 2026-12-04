import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../controllers/planner_controller.dart';
import '../models/plan.dart';
import '../models/spot.dart';
import '../theme.dart';
import '../widgets/state_views.dart';
import 'spot_detail_screen.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  static const _companions = ['혼자', '친구', '연인', '아이와', '부모님'];
  // 내 주제(술 · 특산품)를 일정에 넣는 선택 칸. 서버가 DB 의 양조장 · 시장만 넣습니다.
  static const _includes = [
    ('brewery', '🍶 양조장 들르기'),
    ('season', '🍊 제철 특산품 맛보기'),
  ];
  static const _examples = ['비 오는 날 실내 위주', '부모님과 많이 걷지 않는 코스', '아이와 바다·체험 여행'];

  final _message = TextEditingController();
  late final PlannerController _controller;
  int _days = 2;
  String _companion = '';
  DateTime? _startDate;
  final Set<String> _include = {};
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _controller = PlannerController(api: AppScope.of(context).api);
  }

  @override
  void dispose() {
    _controller.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() => _controller.createPlan(
    message: _message.text.trim(),
    days: _days,
    companions: _companion.isEmpty ? null : _companion,
    startDate: _startDate,
    include: _include.toList(),
  );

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
                const LoadingView(message: '제주 여행 일정을 짜고 있어요...'),
              ],
              if (_controller.error != null) ...[
                const SizedBox(height: 12),
                ErrorView(message: _controller.error!, onRetry: _submit),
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
        const Row(
          children: [
            Icon(Icons.auto_awesome, color: AppColors.primary),
            SizedBox(width: 8),
            Text(
              '제주 여행 길잡이',
              style: TextStyle(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'AI 플래너',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          '원하는 여행을 적으면 제주에 등록된 장소만 골라 일정을 만들어 드려요.',
          style: TextStyle(color: AppColors.muted, height: 1.5),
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
            decoration: const InputDecoration(
              labelText: '어떤 여행을 원하세요?',
              hintText: '예: 부모님과 많이 걷지 않고 바다를 보고 싶어요',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '며칠 일정인가요?',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (var day = 1; day <= 3; day++)
                ChoiceChip(
                  label: Text('$day일'),
                  selected: _days == day,
                  onSelected: (_) => setState(() => _days = day),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            '누구와 가나요? · 선택',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final companion in _companions)
                ChoiceChip(
                  label: Text(companion),
                  selected: _companion == companion,
                  onSelected: (_) => setState(
                    () => _companion = _companion == companion ? '' : companion,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            '술 · 특산품도 넣을까요? · 선택',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (value, label) in _includes)
                FilterChip(
                  label: Text(label),
                  selected: _include.contains(value),
                  onSelected: (on) => setState(
                    () => on ? _include.add(value) : _include.remove(value),
                  ),
                ),
            ],
          ),
          if (_include.contains('brewery'))
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                '방문 · 시음 여부는 가기 전에 확인하고, 술을 마신 날에는 운전하지 마세요.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _chooseDate,
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(
              _startDate == null ? '시작 날짜 선택 · 선택' : _formatDate(_startDate!),
            ),
          ),
          if (_startDate != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(() => _startDate = null),
                child: const Text('날짜 지우기'),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _controller.loading || _message.text.trim().isEmpty
                ? null
                : _submit,
            icon: const Icon(Icons.auto_awesome),
            label: Text(_controller.loading ? '일정을 만드는 중...' : '일정 만들기'),
          ),
          const SizedBox(height: 10),
          const Text(
            '예시를 눌러 빠르게 시작해 보세요',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final example in _examples)
                ActionChip(
                  label: Text(example),
                  onPressed: () => setState(() => _message.text = example),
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
                    const Expanded(
                      child: Text(
                        '여행 일정',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text(result.mode == 'ai' ? 'AI 맞춤 추천' : '간단 추천'),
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
          _dayCard(day, spotsById),
        ],
      ],
    );
  }

  Widget _dayCard(PlanDay day, Map<int, Spot> spotsById) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: AppColors.sand,
          child: Row(
            children: [
              const Icon(
                Icons.calendar_month_outlined,
                color: AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                '${day.day}일 차',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              if (day.date != null) ...[
                const SizedBox(width: 8),
                Text(
                  _formatDate(DateTime.parse(day.date!)),
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
              if (day.weather != null) ...[
                const Spacer(),
                Text(
                  day.weather!,
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ],
          ),
        ),
        if (day.items.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              '등록된 장소가 없어요',
              style: TextStyle(color: AppColors.muted),
            ),
          )
        else
          for (var index = 0; index < day.items.length; index++)
            _planItem(
              day.items[index],
              spotsById,
              isLast: index == day.items.length - 1,
            ),
      ],
    ),
  );

  Widget _planItem(
    PlanItem item,
    Map<int, Spot> spotsById, {
    required bool isLast,
  }) {
    final spot = spotsById[item.spotId];
    return InkWell(
      onTap: spot == null
          ? null
          : () =>
                SpotDetailScreen.open(context, spotId: spot.id, initial: spot),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : const Border(bottom: BorderSide(color: AppColors.line)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                item.time,
                style: const TextStyle(
                  color: AppColors.secondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.isBrewery ? '🍶 ${item.title}' : item.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.reason,
                    style: const TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                ],
              ),
            ),
            if (spot != null)
              const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.year}년 ${date.month}월 ${date.day}일';
}
