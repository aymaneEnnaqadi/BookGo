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
    builder: (context) => _MessageDialog(
      title: title,
      message: message,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: AppColors.statusError),
          child: Text(action, textAlign: TextAlign.center),
        ),
        OutlinedButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancel, textAlign: TextAlign.center),
        ),
      ],
    ),
  );
  return isConfirmed ?? false;
}

/// Says that an action is not possible any more. Completes when the user has
/// closed the message.
Future<void> showNotice(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) => showDialog<void>(
  context: context,
  builder: (context) => _MessageDialog(
    title: title,
    message: message,
    actions: [
      OutlinedButton(
        onPressed: () => Navigator.pop(context),
        child: Text(action, textAlign: TextAlign.center),
      ),
    ],
  ),
);

class _MessageDialog extends StatelessWidget {
  const _MessageDialog({
    required this.title,
    required this.message,
    required this.actions,
  });

  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Dialog(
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.list,
              children: actions,
            ),
          ],
        ),
      ),
    );
  }
}
