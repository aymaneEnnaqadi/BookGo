import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/skeleton_block.dart';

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
          SkeletonBlock(width: 0.85, height: 72),
          SizedBox(height: AppSpacing.section),
          SkeletonBlock(width: 0.75, height: 44),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(width: 0.55, height: 44),
          SizedBox(height: AppSpacing.section),
          SkeletonBlock(width: 1, height: 44),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(width: 1, height: 44),
        ],
      ),
    );
  }
}
