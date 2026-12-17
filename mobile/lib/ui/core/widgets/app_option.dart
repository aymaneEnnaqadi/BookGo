import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// One choice with an icon, in a short list where only one can be selected.
class AppOption extends StatelessWidget {
  const AppOption({
    super.key,
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;

  /// Null while a form is sent.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      child: Material(
        color: isSelected ? AppColors.bgSelected : AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.inset,
                vertical: AppSpacing.icon,
              ),
              child: Row(
                spacing: AppSpacing.inset,
                children: [
                  Icon(icon),
                  Expanded(child: Text(label, style: AppTextStyles.body)),
                  if (isSelected) const Icon(Icons.check_rounded),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
