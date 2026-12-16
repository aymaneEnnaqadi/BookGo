import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Short message in the middle of a screen that has nothing else to show.
class MessageBlock extends StatelessWidget {
  const MessageBlock({
    super.key,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: AppTextStyles.title, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.tight),
        Text(
          message,
          style: AppTextStyles.supporting.copyWith(
            color: AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        if (action != null) ...[
          const SizedBox(height: AppSpacing.inset),
          OutlinedButton(onPressed: onAction, child: Text(action)),
        ],
      ],
    );
  }
}
