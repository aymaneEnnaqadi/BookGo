import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// One choice among a few. A check says which one is selected.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;

  /// Null while a form is sent.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? AppColors.bgSelected : AppColors.bgSurface,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.touch),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.inset,
                vertical: AppSpacing.icon,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpacing.icon,
                children: [
                  if (isSelected) const Icon(Icons.check_rounded, size: 18),
                  Flexible(child: Text(label, style: AppTextStyles.label)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
