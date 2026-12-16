import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// The only yellow button of a screen. It is disabled while the form is sent.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.sendingLabel,
    required this.isSending,
    required this.onPressed,
  });

  final String label;
  final String sendingLabel;
  final bool isSending;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isSending ? null : onPressed,
      child: isSending
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: AppSpacing.icon),
                Flexible(child: Text(sendingLabel)),
              ],
            )
          : Text(label, textAlign: TextAlign.center),
    );
  }
}
