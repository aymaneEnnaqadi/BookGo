import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Error under a field or above the button of a form.
class ErrorLine extends StatelessWidget {
  const ErrorLine(this.message, {super.key, this.action});

  final String message;

  /// What the user can do about it, under the message.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.error_rounded, size: 20, color: AppColors.statusError),
        const SizedBox(width: AppSpacing.tight),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  style: AppTextStyles.supporting.copyWith(
                    color: AppColors.statusError,
                  ),
                ),
              ),
              ?action,
            ],
          ),
        ),
      ],
    );
  }
}
