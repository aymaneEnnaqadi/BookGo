import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// One action in a list of actions.
class ActionRow extends StatelessWidget {
  const ActionRow({
    super.key,
    this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
    this.isDestructive = false,
    this.isSelected,
  });

  final IconData? icon;
  final String label;

  /// Null while the action is not possible.
  final VoidCallback? onTap;
  final IconData? trailing;
  final bool isDestructive;

  /// Set when the rows are the choices of a list.
  final bool? isSelected;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? AppColors.statusError : AppColors.textPrimary;
    return Semantics(
      button: true,
      selected: isSelected,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.icon),
            child: Row(
              spacing: AppSpacing.inset,
              children: [
                if (icon != null) Icon(icon, color: color),
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.body.copyWith(color: color),
                  ),
                ),
                if (trailing != null)
                  Icon(trailing, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
