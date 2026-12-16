import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'auto_direction_text.dart';

/// Opens a panel at the bottom of the screen: a title, then [children]. It
/// stays above the keyboard.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required List<Widget> Function(BuildContext context) children,
}) => showModalBottomSheet<T>(
  context: context,
  // Above the tab bar.
  useRootNavigator: true,
  // Long lists and large texts may need more than half of the screen.
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.inset,
        AppSpacing.section,
        AppSpacing.inset,
        AppSpacing.section + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: AutoDirectionText(title, style: AppTextStyles.title),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.tight),
            Text(
              subtitle,
              style: AppTextStyles.supporting.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.inset),
          ...children(context),
        ],
      ),
    ),
  ),
);
