import 'package:flutter/material.dart';

/// 가로로 넘기는 칩 줄. 테마 칩(홈 · 탐색)과 달 칩(술 · 특산품)에서 함께 씁니다.
/// [selected] 와 같은 칩이 주황색으로 채워집니다. 누르면 [onSelect] 로 그 글자를 넘깁니다.
class ChipRow extends StatelessWidget {
  const ChipRow({super.key, required this.labels, required this.onSelect, this.selected, this.display});
  final List<String> labels;
  final String? selected;
  final ValueChanged<String> onSelect;

  /// 보이는 글만 바꾸는 함수(번역용). 누를 때 넘기는 값은 원래 글 그대로입니다.
  final String Function(String)? display;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) =>
            ChoiceChip(label: Text(display?.call(labels[i]) ?? labels[i]), selected: labels[i] == selected, onSelected: (_) => onSelect(labels[i])),
      ),
    );
  }
}
