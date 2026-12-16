import 'package:flutter/material.dart';

import '../../../domain/models/app_exception.dart';
import 'message_block.dart';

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
    return MessageBlock(
      title: title,
      message: message,
      action: 'Réessayer',
      onAction: onRetry,
    );
  }
}
