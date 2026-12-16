import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';

/// Gray blocks in place of the profile while it loads.
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chargement du profil',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.inset),
        children: const [
          _Block(width: 0.85, height: 72),
          SizedBox(height: AppSpacing.section),
          _Block(width: 0.75, height: 44),
          SizedBox(height: AppSpacing.list),
          _Block(width: 0.55, height: 44),
          SizedBox(height: AppSpacing.section),
          _Block(width: 1, height: 44),
          SizedBox(height: AppSpacing.list),
          _Block(width: 1, height: 44),
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.width, required this.height});

  /// Part of the available width, from 0 to 1.
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: width,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.cover),
        ),
      ),
    );
  }
}
