import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'auto_direction_text.dart';
import 'book_cover.dart';
import 'skeleton_block.dart';
import 'status_badge.dart';

/// A book in a list: small cover, title, one more text and a status.
class BookRow extends StatelessWidget {
  const BookRow({
    super.key,
    required this.title,
    required this.coverUrl,
    required this.subtitle,
    this.subtitleLines = 1,
    required this.status,
    required this.onTap,
  });

  final String title;
  final String? coverUrl;
  final String subtitle;
  final int subtitleLines;
  final StatusBadge status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // Not merged with a heading above it.
      container: true,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.cover),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.list,
          children: [
            SizedBox(
              width: 64,
              child: BookCover(
                title: title,
                coverUrl: coverUrl,
                size: CoverSize.small,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.tight,
                children: [
                  AutoDirectionText(
                    title,
                    style: AppTextStyles.body,
                    maxLines: 2,
                  ),
                  AutoDirectionText(
                    subtitle,
                    style: AppTextStyles.supporting.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    maxLines: subtitleLines,
                  ),
                  status,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A list of [BookRow] while it loads.
class BookRowsSkeleton extends StatelessWidget {
  const BookRowsSkeleton({super.key, required this.label});

  /// For screen readers.
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Column(
        spacing: AppSpacing.section,
        children: [
          for (final title in const [0.9, 0.7, 0.8])
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.list,
              children: [
                const SizedBox(
                  width: 64,
                  child: AspectRatio(
                    aspectRatio: 2 / 3,
                    child: SkeletonBlock(),
                  ),
                ),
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
