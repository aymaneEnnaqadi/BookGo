import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/incident_repository.dart';
import '../../../../domain/models/incident.dart';
import '../../../../domain/use_cases/incident_validation.dart';
import '../../../core/forms/form_view_model.dart';
import 'report_view_model.dart';

final sendReportViewModelProvider = NotifierProvider.autoDispose
    .family<SendReportViewModel, FormStatus, ReportTarget>(
      SendReportViewModel.new,
    );

/// M10, sending of the form.
class SendReportViewModel extends FormViewModel {
  SendReportViewModel(this.target);

  /// Names of the fields in the API.
  static const category = 'category';
  static const description = 'description';

  final ReportTarget target;

  /// Returns whether the report was sent. The list then shows it.
  Future<bool> send({
    required String borrowingId,
    required IncidentCategory? chosen,
    required String text,
  }) => submit(
    errors: {
      category: validateIncidentCategory(chosen),
      description: validateIncidentDescription(text),
    },
    send: () => thenReload(
      () => ref
          .read(incidentRepositoryProvider)
          .report(
            borrowingId: borrowingId,
            deliveryId: target.deliveryId,
            category: chosen!,
            description: text,
          ),
      screen: reportViewModelProvider(target).future,
    ),
  );
}
