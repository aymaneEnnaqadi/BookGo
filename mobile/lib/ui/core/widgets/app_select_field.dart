import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'action_row.dart';
import 'app_sheet.dart';
import 'field_frame.dart';

/// Field whose value is chosen in a list, opened in a panel.
class AppSelectField<T> extends StatelessWidget {
  const AppSelectField({
    super.key,
    required this.label,
    required this.hint,
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onChanged,
    this.error,
    this.readOnly = false,
  });

  final String label;

  /// Shown while nothing is chosen.
  final String hint;
  final T? value;
  final List<T> options;
  final String Function(T option) labelOf;
  final ValueChanged<T> onChanged;
  final String? error;
  final bool readOnly;

  Future<void> _choose(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final choice = await showAppSheet<T>(
      context,
      title: label,
      children: (context) => [
        for (final option in options)
          ActionRow(
            label: labelOf(option),
            isSelected: option == value,
            trailing: option == value ? Icons.check_rounded : null,
            onTap: () => Navigator.pop(context, option),
          ),
      ],
    );
    if (choice != null) onChanged(choice);
  }

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    final text = value == null ? hint : labelOf(value);
    final border = BorderRadius.circular(AppRadius.field);
    return FieldFrame(
      label: label,
      error: error,
      child: Semantics(
        button: true,
        label: label,
        value: text,
        excludeSemantics: true,
        onTap: readOnly ? null : () => _choose(context),
        child: InkWell(
          onTap: readOnly ? null : () => _choose(context),
          borderRadius: border,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSize.touch),
            // Same text position as in a text field with an outline.
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.inset,
              AppSpacing.list,
              AppSpacing.list,
              AppSpacing.list,
            ),
            decoration: BoxDecoration(
              borderRadius: border,
              border: Border.all(
                color: error == null
                    ? AppColors.textSecondary
                    : AppColors.statusError,
              ),
            ),
            child: Row(
              spacing: AppSpacing.icon,
              children: [
                Expanded(
                  child: Text(
                    text,
                    style: AppTextStyles.body.copyWith(
                      color: value == null
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                const Icon(Icons.expand_more_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
