import 'package:flutter/material.dart';

import '../../../domain/models/app_exception.dart';
import '../theme/app_tokens.dart';

/// Replaces the content of a screen that could not be loaded.
class LoadError extends StatelessWidget {
  const LoadError({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final (title, message) = switch (error) {
      AppException(code: AppException.networkCode) => (
        'Connexion impossible',
        'Vérifiez votre réseau, puis réessayez.',
      ),
      AppException(:final message) => ('Chargement impossible', message),
      _ => (
        'Chargement impossible',
        'Une erreur est survenue. Réessayez plus tard.',
      ),
    };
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
        const SizedBox(height: AppSpacing.inset),
        OutlinedButton(onPressed: onRetry, child: const Text('Réessayer')),
      ],
    );
  }
}
