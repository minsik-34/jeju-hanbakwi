import 'package:flutter/material.dart';

import '../i18n/i18n.dart';
import '../models/plan.dart';
import '../models/spot.dart';
import '../theme.dart';

/// 하루 일정 카드. AI 플래너 결과와 "내 일정"이 같은 모양으로 보이도록 함께 씁니다(웹의 ItineraryView).
/// 관광지 줄을 누르면 onOpenSpot 을 부릅니다. spotsById 에 있으면 그 자료도 함께 넘겨 상세가 바로 그려집니다.
class ItineraryDayCard extends StatelessWidget {
  const ItineraryDayCard({super.key, required this.day, this.spotsById = const {}, this.onOpenSpot});

  final PlanDay day;
  final Map<int, Spot> spotsById;
  final void Function(int spotId, Spot? spot)? onOpenSpot;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: AppColors.sand,
          child: Row(
            children: [
              const Icon(Icons.calendar_month_outlined, color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Text(
                context.t('planner.dayN', params: {'day': day.day}),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              if (day.date != null) ...[
                const SizedBox(width: 8),
                Text(_formatDate(context, DateTime.parse(day.date!)), style: const TextStyle(color: AppColors.muted)),
              ],
              if (day.weather != null) ...[
                const Spacer(),
                Text(day.weather!, style: const TextStyle(color: AppColors.muted)),
              ],
            ],
          ),
        ),
        if (day.items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(context.t('planner.noPlaces'), style: const TextStyle(color: AppColors.muted)),
          )
        else
          for (var index = 0; index < day.items.length; index++)
            _item(context, day.items[index], isLast: index == day.items.length - 1),
      ],
    ),
  );

  Widget _item(BuildContext context, PlanItem item, {required bool isLast}) {
    final spotId = item.isBrewery ? null : item.spotId;
    final open = onOpenSpot;
    return InkWell(
      onTap: spotId == null || open == null ? null : () => open(spotId, spotsById[spotId]),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: isLast ? null : const Border(bottom: BorderSide(color: AppColors.line)),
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
                context.tx(item.time),
                style: const TextStyle(color: AppColors.secondary, fontSize: 12, fontWeight: FontWeight.w700),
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
                  Text(item.reason, style: const TextStyle(color: AppColors.muted, height: 1.4)),
                ],
              ),
            ),
            if (spotId != null && open != null) const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }

  String _formatDate(BuildContext context, DateTime date) =>
      context.t('planner.date', params: {'year': date.year, 'month': date.month, 'day': date.day});
}
