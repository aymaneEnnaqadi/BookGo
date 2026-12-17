import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/incident.dart';
import '../services/incident_api.dart';

final incidentRepositoryProvider = Provider<IncidentRepository>(
  (ref) => IncidentRepository(
    ref.watch(incidentApiProvider),
    onChanged: ref.read(incidentChangesProvider.notifier)._add,
  ),
);

/// Changes when the user sends a report. The screens that show reports listen
/// to it, to load them again.
final incidentChangesProvider = NotifierProvider<IncidentChanges, int>(
  IncidentChanges.new,
);

class IncidentChanges extends Notifier<int> {
  @override
  int build() => 0;

  void _add() => state++;
}

/// Every method throws an `AppException` on failure.
class IncidentRepository {
  const IncidentRepository(this._api, {required this.onChanged});

  /// More than a member writes about one borrowing.
  static const _shown = 100;

  final IncidentApi _api;
  final void Function() onChanged;

  /// The reports of the user about a borrowing, the newest first.
  Future<List<Incident>> getReports(String borrowingId) async => [
    for (final incident in await _api.search(
      borrowingId: borrowingId,
      size: _shown,
    ))
      incident.toDomain(),
  ];

  /// [description] must be valid. Sending the same open report again gives
  /// the first one.
  Future<Incident> report({
    required String borrowingId,
    required String? deliveryId,
    required IncidentCategory category,
    required String description,
  }) async {
    final Incident incident;
    try {
      incident = (await _api.report(
        borrowingId: borrowingId,
        deliveryId: deliveryId,
        category: category.code,
        description: description.trim(),
      )).toDomain();
    } finally {
      // Also after a failure: the report can exist without its answer.
      onChanged();
    }
    return incident;
  }
}
