import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'app_chip.dart';

/// Filters of a list, on one line that scrolls.
class AppChipBar<T> extends StatelessWidget {
  const AppChipBar({
    super.key,
    required this.options,
    required this.labelOf,
    required this.selected,
    required this.onChanged,
  });

  final List<T> options;
  final String Function(T option) labelOf;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.inset),
      child: Row(
        spacing: AppSpacing.icon,
        children: [
          for (final option in options)
            AppChip(
              label: labelOf(option),
              isSelected: option == selected,
              onTap: () => onChanged(option),
            ),
        ],
      ),
    );
  }
}
