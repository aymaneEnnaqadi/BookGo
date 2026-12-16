import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Asks before an action that removes something. Returns whether the user
/// accepted.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  String cancel = 'Annuler',
}) async {
  final isConfirmed = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.section),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.section),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.inset),
            Text(message, style: AppTextStyles.body),
            const SizedBox(height: AppSpacing.inset),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.statusError,
              ),
              child: Text(action, textAlign: TextAlign.center),
            ),
            const SizedBox(height: AppSpacing.list),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(cancel, textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    ),
  );
  return isConfirmed ?? false;
}
