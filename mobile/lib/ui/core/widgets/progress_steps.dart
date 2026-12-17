import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

enum StepProgress {
  done('Terminé'),
  now('En cours'),
  next('À venir');

  const StepProgress(this.label);

  /// For screen readers.
  final String label;
}

typedef ProgressStep = ({String label, String? time, StepProgress state});

/// The steps of a delivery, from the first to the last.
class ProgressSteps extends StatelessWidget {
  const ProgressSteps(this.steps, {super.key});

  final List<ProgressStep> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.inset,
      children: [for (final step in steps) _Step(step)],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.step);

  final ProgressStep step;

  @override
  Widget build(BuildContext context) {
    final (:label, :time, :state) = step;
    final color = state == StepProgress.next
        ? AppColors.textSecondary
        : AppColors.textPrimary;
    return MergeSemantics(
      child: Semantics(
        value: state.label,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.list,
          children: [
            SizedBox(
              width: 24,
              height: MediaQuery.textScalerOf(context).scale(24),
              child: Center(child: _mark),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.tight,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.body.copyWith(
                      color: color,
                      fontWeight: state == StepProgress.now
                          ? FontWeight.w600
                          : null,
                    ),
                  ),
                  if (time != null)
                    Text(
                      time,
                      style: AppTextStyles.supporting.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget get _mark => step.state == StepProgress.done
      ? const Icon(
          Icons.check_circle_rounded,
          size: 20,
          color: AppColors.statusSuccess,
        )
      : Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: step.state == StepProgress.now
                ? AppColors.statusProgress
                : null,
            border: step.state == StepProgress.now
                ? null
                : Border.all(color: AppColors.textSecondary, width: 2),
            shape: BoxShape.circle,
          ),
        );
}
