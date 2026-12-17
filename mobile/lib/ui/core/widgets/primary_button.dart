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
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isSending ? null : onPressed,
      child: isSending
          ? SendingLabel(sendingLabel)
          : Text(label, textAlign: TextAlign.center),
    );
  }
}

/// Text of a disabled button while its action is sent.
class SendingLabel extends StatelessWidget {
  const SendingLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: AppSpacing.icon,
      children: [
        const SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.textSecondary,
          ),
        ),
        Flexible(child: Text(text)),
      ],
    );
  }
}
