import 'package:flutter/material.dart';

import '../../../domain/models/book.dart';
import '../../../domain/models/borrowing.dart';
import '../../../domain/models/delivery.dart';
import '../../../domain/models/driver_profile.dart';
import '../../../domain/models/incident.dart';
import '../theme/app_tokens.dart';

/// Dot and text of a status. The color never says anything alone.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.color});

  StatusBadge.book(BookStatus status, {super.key})
    : label = status.label,
      color = switch (status) {
        BookStatus.available => AppColors.statusSuccess,
        BookStatus.reserved => AppColors.statusPending,
        BookStatus.borrowed => AppColors.statusProgress,
        BookStatus.unavailable => AppColors.textSecondary,
      };

  StatusBadge.borrowing(BorrowingStatus status, {super.key})
    : label = status.label,
      color = switch (status) {
        BorrowingStatus.pending => AppColors.statusPending,
        BorrowingStatus.accepted ||
        BorrowingStatus.borrowed ||
        BorrowingStatus.returning => AppColors.statusProgress,
        BorrowingStatus.completed => AppColors.statusSuccess,
        BorrowingStatus.rejected => AppColors.statusError,
        BorrowingStatus.cancelled => AppColors.textSecondary,
      };

  StatusBadge.delivery(DeliveryStatus status, {super.key})
    : label = status.label,
      color = switch (status) {
        DeliveryStatus.pending => AppColors.statusPending,
        DeliveryStatus.assigned ||
        DeliveryStatus.pickedUp ||
        DeliveryStatus.inTransit ||
        DeliveryStatus.delivered => AppColors.statusProgress,
        DeliveryStatus.completed => AppColors.statusSuccess,
        DeliveryStatus.cancelled => AppColors.textSecondary,
        DeliveryStatus.failed => AppColors.statusError,
      };

  StatusBadge.application(ApplicationStatus status, {super.key})
    : label = status.label,
      color = switch (status) {
        ApplicationStatus.pending => AppColors.statusPending,
        ApplicationStatus.approved => AppColors.statusSuccess,
        ApplicationStatus.rejected => AppColors.statusError,
      };

  StatusBadge.incident(IncidentStatus status, {super.key})
    : label = status.label,
      color = switch (status) {
        IncidentStatus.open => AppColors.statusPending,
        IncidentStatus.resolved => AppColors.statusSuccess,
      };

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.icon,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        Flexible(child: Text(label, style: AppTextStyles.label)),
      ],
    );
  }
}
