import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/skeleton_block.dart';

/// Gray blocks in place of M09 while it loads.
class DriverApplicationSkeleton extends StatelessWidget {
  const DriverApplicationSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Semantics(
        label: 'Chargement de la candidature',
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.inset,
            AppSpacing.icon,
            AppSpacing.inset,
            AppSpacing.inset,
          ),
          children: const [
            SkeletonBlock(width: 0.85, height: 36),
            SizedBox(height: AppSpacing.list),
            SkeletonBlock(width: 0.55, height: 20),
            Card(
              margin: EdgeInsets.symmetric(vertical: AppSpacing.section),
              child: SizedBox(height: 104),
            ),
            SkeletonBlock(width: 0.5, height: 44),
          ],
        ),
      ),
    );
  }
}
