import 'package:flutter/material.dart';

import '../models/spot.dart';
import '../theme.dart';

/// 관광지 사진. 사진이 없거나(null) 불러오기에 실패하면 [FallbackArt] 를 보여 줍니다.
class SpotImage extends StatelessWidget {
  const SpotImage({super.key, required this.spot, this.height, this.iconSize = 40});
  final Spot spot;
  final double? height;
  final double iconSize;

  @override
  Widget build(BuildContext context) =>
      NetworkPhoto(url: spot.imageUrl, tags: spot.themeTags, height: height, iconSize: iconSize);
}

/// 주소로 사진을 보여 줍니다. 주소가 없거나 불러오기에 실패하면 [FallbackArt].
/// 관광지 사진과 특산품 사진이 함께 씁니다.
class NetworkPhoto extends StatelessWidget {
  const NetworkPhoto({super.key, required this.url, this.tags = const [], this.height, this.iconSize = 40});
  final String? url;
  final List<String> tags; // 대체 그림의 색을 고르는 데 씁니다
  final double? height;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final fallback = FallbackArt(tags: tags, height: height, iconSize: iconSize);
    final url = this.url;
    if (url == null || url.isEmpty) return fallback;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Image.network(
        url,
        fit: BoxFit.cover,
        // 사진을 받아 오는 동안에도 대체 그림을 깔아 두면 깜빡임이 적습니다.
        loadingBuilder: (context, child, progress) => progress == null ? child : fallback,
        errorBuilder: (context, error, stack) => fallback,
      ),
    );
  }
}

/// 대체 그림: 테마에 따라 색이 다른 부드러운 그라데이션 + 가운데 작은 아이콘.
/// 바다 = 틸 계열, 오름·숲 = 초록 계열, 그 밖 = 오렌지·모래 계열 (docs/design.md).
class FallbackArt extends StatelessWidget {
  const FallbackArt({super.key, required this.tags, this.height, this.iconSize = 40});
  final List<String> tags;
  final double? height;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final List<Color> colors;
    final IconData icon;
    if (tags.contains('바다')) {
      colors = const [Color(0xFFCCEFEA), Color(0xFF7CC8BF)];
      icon = Icons.waves;
    } else if (tags.contains('오름') || tags.contains('숲')) {
      colors = const [Color(0xFFDDEFD2), Color(0xFF9CCB8A)];
      icon = Icons.park;
    } else {
      colors = const [Color(0xFFFFE4CF), Color(0xFFF3D7B5)];
      icon = Icons.landscape;
    }
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
      ),
      child: Center(
        child: Icon(icon, size: iconSize, color: AppColors.ink.withValues(alpha: 0.35)),
      ),
    );
  }
}
