import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/skeleton_block.dart';

const _cover = AspectRatio(aspectRatio: 2 / 3, child: SkeletonBlock());

/// M01 while the books load.
class CatalogueSkeleton extends StatelessWidget {
  const CatalogueSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget card(double title, double author) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.list,
        children: [
          _cover,
          SkeletonBlock(width: title, height: 16),
          SkeletonBlock(width: author, height: 16),
        ],
      ),
    );
    return Semantics(
      label: 'Chargement des livres',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.list,
        children: [card(0.9, 0.6), card(0.8, 0.5)],
      ),
    );
  }
}

/// M03 while the books load.
class LibrarySkeleton extends StatelessWidget {
  const LibrarySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chargement de vos livres',
      child: Column(
        spacing: AppSpacing.section,
        children: [
          for (final title in const [0.9, 0.7, 0.8])
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.list,
              children: [
                const SizedBox(width: 64, child: _cover),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.list,
                    children: [
                      SkeletonBlock(width: title, height: 24),
                      const SkeletonBlock(width: 0.5, height: 20),
                      const SkeletonBlock(width: 0.4, height: 20),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// M02 while the book loads.
class BookDetailSkeleton extends StatelessWidget {
  const BookDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chargement du livre',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.inset,
          0,
          AppSpacing.inset,
          AppSpacing.inset,
        ),
        children: const [
          Center(child: SizedBox(width: 200, child: _cover)),
          SizedBox(height: AppSpacing.section),
          SkeletonBlock(width: 0.85, height: 36),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(width: 0.5, height: 24),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(width: 0.3, height: 20),
          SizedBox(height: AppSpacing.section),
          SkeletonBlock(height: 24),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(width: 0.7, height: 24),
        ],
      ),
    );
  }
}
