import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/borrowing_repository.dart';
import '../../../../data/repositories/delivery_repository.dart';
import '../../../../data/repositories/incident_repository.dart';
import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/delivery.dart';
import '../../../../domain/models/incident.dart';

/// What the report is about: a delivery, or else the whole borrowing. The
/// driver knows only the delivery.
typedef ReportTarget = ({String? borrowingId, String? deliveryId});

/// The subject of the report, and the reports that the user already sent.
@immutable
class ReportPage {
  const ReportPage({
    required this.borrowingId,
    required this.subject,
    required this.reports,
  });

  final String borrowingId;

  /// For example « Retour de La Boîte à merveilles ».
  final String subject;

  /// The newest first.
  final List<Incident> reports;
}

final reportViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<ReportViewModel, ReportPage, ReportTarget>(
      ReportViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// M10, what the screen shows around the form.
class ReportViewModel extends AsyncNotifier<ReportPage> {
  ReportViewModel(this.target);

  final ReportTarget target;

  @override
  Future<ReportPage> build() async {
    ref.listen(incidentChangesProvider, (_, _) => ref.invalidateSelf());
    final (borrowingId, subject) = await _subject();
    final reports = await ref
        .read(incidentRepositoryProvider)
        .getReports(borrowingId);
    return ReportPage(
      borrowingId: borrowingId,
      subject: subject,
      reports: reports,
    );
  }

  Future<(String, String)> _subject() async {
    if (target.deliveryId case final deliveryId?) {
      final mission = await ref
          .read(deliveryRepositoryProvider)
          .getMission(deliveryId);
      if (mission is! Delivery) {
        throw const AppException(
          code: AppException.notFoundCode,
          message: 'Cette livraison est introuvable.',
        );
      }
      final way = mission.isReturn ? 'Retour' : 'Livraison';
      return (mission.borrowingId, '$way de ${mission.bookTitle}');
    }
    final borrowing = await ref
        .read(borrowingRepositoryProvider)
        .getBorrowing(target.borrowingId!);
    return (borrowing.id, 'Emprunt de ${borrowing.bookTitle}');
  }

  /// Completes when the page is there, or has failed.
  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } on Exception {
      // The screen shows the error of the state.
    }
  }
}
