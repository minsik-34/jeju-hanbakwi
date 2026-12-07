import 'package:flutter/material.dart';

import '../i18n/i18n.dart';
import '../models/spot.dart';
import '../theme.dart';
import 'spot_image.dart';

/// 실내 · 실외 뱃지. 카드와 상세에서 함께 씁니다(웹의 IndoorBadge).
class IndoorBadge extends StatelessWidget {
  const IndoorBadge({super.key, required this.indoor});
  final bool indoor;

  @override
  Widget build(BuildContext context) =>
      Pill(context.t(indoor ? 'explore.indoor' : 'explore.outdoor'));
}

/// 작은 알약 뱃지(틸 글자). 실내/실외 · 어울리는 음식 등에 씁니다.
class Pill extends StatelessWidget {
  const Pill(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.secondary,
        ),
      ),
    );
  }
}

/// 관광지 카드 한 장. 홈의 가로 목록과 탐색 그리드에서 함께 씁니다.
/// 사진 → 분류 · 지역 · 실내/실외 → 이름 → 한 줄 소개 (웹의 SpotCard 와 같은 순서)
/// 높이는 부모가 정해 주므로(SizedBox 또는 그리드 mainAxisExtent) 글이 넘치면 줄입니다.
class SpotCard extends StatelessWidget {
  const SpotCard({
    super.key,
    required this.spot,
    required this.onTap,
    this.heart,
  });
  final Spot spot;
  final VoidCallback onTap;

  /// 카드 오른쪽 위에 얹는 ♡(없으면 안 보임). 카드 전체를 누르는 영역과 따로 눌립니다.
  final Widget? heart;

  /// 카드 높이 권장값.
  static const double height = 290;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Stack(
        children: [
          Positioned.fill(
            child: InkWell(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SpotImage(spot: spot, height: 160),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${context.tx(spot.category)} · ${context.tx(spot.area)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              IndoorBadge(indoor: spot.indoor),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            spot.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Expanded(
                            child: Text(
                              spot.oneLiner,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (heart != null) Positioned(top: 4, right: 4, child: heart!),
        ],
      ),
    );
  }
}
