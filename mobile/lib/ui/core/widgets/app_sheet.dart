import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'auto_direction_text.dart';

/// Opens a panel at the bottom of the screen: a title, then [children].
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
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
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.inset,
        vertical: AppSpacing.section,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: AutoDirectionText(title, style: AppTextStyles.title),
          ),
          const SizedBox(height: AppSpacing.inset),
          ...children(context),
        ],
      ),
    ),
  ),
);
