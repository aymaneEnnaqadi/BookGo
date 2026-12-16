import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'error_line.dart';

/// Buttons that stay at the bottom of a screen.
class BottomActions extends StatelessWidget {
  const BottomActions({super.key, this.error, required this.children});

  /// Above the buttons.
  final String? error;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    return SafeArea(
      minimum: const EdgeInsets.only(bottom: AppSpacing.section),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.inset,
          AppSpacing.list,
          AppSpacing.inset,
          0,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.icon,
          children: [if (error != null) ErrorLine(error), ...children],
        ),
      ),
    );
  }
}
