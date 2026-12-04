import 'package:flutter/material.dart';

import '../i18n/i18n.dart';
import '../theme.dart';

/// 언어 고르기 버튼(웹 Header 의 언어 선택과 같은 역할).
class LanguageMenu extends StatelessWidget {
  const LanguageMenu({super.key, required this.controller});
  final LanguageController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => PopupMenuButton<AppLang>(
        tooltip: context.t('common.language'),
        initialValue: controller.lang,
        onSelected: controller.set,
        itemBuilder: (_) => [
          for (final l in AppLang.values)
            PopupMenuItem(value: l, child: Text(l.label)),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.language, size: 16, color: AppColors.ink),
              const SizedBox(width: 4),
              Text(
                controller.lang.label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
