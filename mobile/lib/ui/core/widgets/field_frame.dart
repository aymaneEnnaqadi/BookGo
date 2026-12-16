import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'error_line.dart';

/// Label above a field, and its help or its error under it.
class FieldFrame extends StatelessWidget {
  const FieldFrame({
    super.key,
    required this.label,
    this.help,
    this.error,
    this.errorAction,
    required this.child,
  });

  final String label;
  final String? help;
  final String? error;
  final Widget? errorAction;

  /// It carries the label for screen readers.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    final help = this.help;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: Text(label, style: AppTextStyles.label)),
        const SizedBox(height: AppSpacing.tight),
        child,
        if (error != null) ...[
          const SizedBox(height: AppSpacing.tight),
          ErrorLine(error, action: errorAction),
        ] else if (help != null) ...[
          const SizedBox(height: AppSpacing.tight),
          Text(
            help,
            style: AppTextStyles.supporting.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}
