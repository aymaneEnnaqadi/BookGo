import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Gray block in place of a text or a picture while it loads.
class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock({super.key, this.width = 1, this.height});

  /// Part of the available width, from 0 to 1.
  final double width;

  /// Null when the parent decides the height.
  final double? height;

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
