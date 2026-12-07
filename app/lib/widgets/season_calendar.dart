import 'package:flutter/material.dart';

import '../controllers/loader.dart';
import '../i18n/i18n.dart';
import '../local.dart';
import '../models/local.dart';
import '../theme.dart';
import 'state_views.dart';

/// 제철 달력: 가로 1~12월, 세로 특산품. 제철 달은 색이 칠해지고 고른 달 열은 강조합니다.
/// 달 머리글이나 칸을 누르면 그 달로 바꿉니다([onPick]). 웹의 components/SeasonCalendar.tsx 와 같은 구성입니다.
/// 이름 칸은 고정하고 12칸만 가로로 밀어 볼 수 있습니다(좁은 화면에서 넘치지 않게).
class SeasonCalendar extends StatelessWidget {
  const SeasonCalendar({super.key, required this.products, required this.month, required this.onPick});
  final Loader<ProductList> products;
  final int month;
  final ValueChanged<int> onPick;

  static const _nameWidth = 116.0;
  static const _cellWidth = 40.0;
  static const _rowHeight = 46.0;

  @override
  Widget build(BuildContext context) {
    if (products.loading) return const LoadingView();
    if (products.error != null) return ErrorView(message: products.error!, onRetry: products.load);
    final rows = seasonRows(products.data?.items ?? const []);
    final monthName = context.t('local.month.$month');
    if (rows.isEmpty) return Text(context.t('local.nowNone', params: {'month': monthName}));

    final now = inSeason(rows, month);
    final sorted = sortForMonth(rows, month);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(AppRadius.card)),
          child: Text(
            now.isEmpty
                ? context.t('local.nowNone', params: {'month': monthName})
                : context.t('local.nowInSeason', params: {'month': monthName, 'names': now.map((r) => r.name).join(', ')}),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 8),
        Text(context.t('local.calendarHint'), style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: _nameWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _headerCell(context.t('local.calendarProduct')),
                    for (final row in sorted) _nameCell(context, row),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Column(
                    children: [
                      Row(children: [for (final m in months) _monthHeader(context, m)]),
                      for (final row in sorted) Row(children: [for (var m = 1; m <= 12; m++) _cell(context, row, m)]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _headerCell(String text) => Container(
    height: _rowHeight,
    alignment: Alignment.centerLeft,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
  );

  Widget _monthHeader(BuildContext context, int m) {
    final name = context.t('local.month.$m');
    return SizedBox(
      width: _cellWidth,
      height: _rowHeight,
      child: Material(
        color: m == month ? AppColors.primarySoft : Colors.transparent,
        child: InkWell(
          onTap: () => onPick(m),
          child: Center(
            child: Text(name, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: m == month ? AppColors.primaryDark : null)),
          ),
        ),
      ),
    );
  }

  Widget _nameCell(BuildContext context, SeasonRow row) {
    final spans = seasonSpans(row.cells);
    String monthName(int m) => context.t('local.month.$m');
    final spanText = row.allYear
        ? context.t('local.yearRound')
        : spans
              .map((s) => s.from == s.to ? monthName(s.from) : context.t('local.calendarSpan', params: {'from': monthName(s.from), 'to': monthName(s.to)}))
              .join(' · ');
    return Container(
      height: _rowHeight,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(row.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          Text(spanText, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, SeasonRow row, int m) {
    final on = row.cells[m - 1];
    final label = context.t(on ? 'local.calendarCell' : 'local.calendarCellOff', params: {'name': row.name, 'month': context.t('local.month.$m')});
    return Container(
      width: _cellWidth,
      height: _rowHeight,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: m == month ? AppColors.primarySoft.withValues(alpha: 0.6) : null,
        border: const Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: () => onPick(m),
          borderRadius: BorderRadius.circular(4),
          child: Container(
            decoration: BoxDecoration(color: on ? AppColors.primary : AppColors.sand, borderRadius: BorderRadius.circular(4)),
          ),
        ),
      ),
    );
  }
}
