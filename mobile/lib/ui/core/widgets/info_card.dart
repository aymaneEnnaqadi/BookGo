import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// What happens now and who must act, on a gray background.
class InfoCard extends StatelessWidget {
  const InfoCard({super.key, this.title, required this.message});

  final String? title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    return MergeSemantics(
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.inset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.tight,
            children: [
              if (title != null) Text(title, style: AppTextStyles.title),
              Text(message, style: AppTextStyles.body),
            ],
          ),
        ),
      ),
    );
  }
}
