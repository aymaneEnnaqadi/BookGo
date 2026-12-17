import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// The way of a book: where it is taken, then where it is given.
class RouteStops extends StatelessWidget {
  const RouteStops({super.key, required this.from, required this.to});

  final Widget from;
  final Widget to;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Stop(isLast: false, child: from),
        _Stop(isLast: true, child: to),
      ],
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({required this.isLast, required this.child});

  static const _dot = 12.0;

  final bool isLast;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // In the middle of the first line of text.
    final top = (MediaQuery.textScalerOf(context).scale(20) - _dot) / 2;
    return Stack(
      children: [
        if (!isLast)
          Positioned(
            left: 9,
            top: top + _dot + AppSpacing.tight,
            bottom: -top,
            child: Container(
              width: 2,
              color: AppColors.textSecondary.withValues(alpha: 0.4),
            ),
          ),
        Positioned(
          left: 4,
          top: top,
          child: Container(
            width: _dot,
            height: _dot,
            decoration: BoxDecoration(
              color: isLast ? AppColors.textPrimary : null,
              border: Border.all(color: AppColors.textPrimary, width: 2),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.group,
            bottom: isLast ? 0 : AppSpacing.section,
          ),
          child: child,
        ),
      ],
    );
  }
}

/// Text of a stop: what happens there, the person or the city, the address.
class RouteStop extends StatelessWidget {
  const RouteStop({super.key, required this.label, this.name, this.address});

  final String label;
  final String? name;
  final String? address;

  @override
  Widget build(BuildContext context) {
    final name = this.name;
    final address = this.address;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.tight,
        children: [
          Text(
            label,
            style: AppTextStyles.supporting.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          if (name != null) Text(name, style: AppTextStyles.title),
          if (address != null) Text(address, style: AppTextStyles.body),
        ],
      ),
    );
  }
}
