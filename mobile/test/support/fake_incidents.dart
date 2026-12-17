import 'package:bookgo/data/models/incident_model.dart';
import 'package:bookgo/data/services/incident_api.dart';

IncidentModel incidentModel({
  String id = 'incident',
  String borrowingId = '30000000-0000-4000-8000-000000000001',
  String? deliveryId,
  String category = 'DELAY',
  String description = "Le livreur n'est pas venu à l'heure prévue.",
  String status = 'OPEN',
  String? resolution,
  String createdAt = '2026-12-17T12:00:00Z',
}) => IncidentModel(
  id: id,
  borrowingId: borrowingId,
  deliveryId: deliveryId,
  category: category,
  description: description,
  status: status,
  resolution: resolution,
  createdAt: createdAt,
);

/// Answers like Delivery Service to the author of the reports.
class FakeIncidentApi implements IncidentApi {
  FakeIncidentApi([List<IncidentModel>? incidents])
    : incidents = incidents ?? [];

  /// The newest first.
  List<IncidentModel> incidents;

  /// Method names and values received, in order.
  final calls = <String>[];

  Future<void> Function() beforeReport = () async {};
  Future<void> Function() beforeSearch = () async {};

  @override
  Future<IncidentModel> report({
    required String borrowingId,
    required String? deliveryId,
    required String category,
    required String description,
  }) async {
    calls.add('report ${deliveryId ?? '-'} $category $description');
    await beforeReport();
    final incident = incidentModel(
      id: 'incident-${incidents.length}',
      borrowingId: borrowingId,
      deliveryId: deliveryId,
      category: category,
      description: description,
      createdAt: '2026-12-17T15:30:00Z',
    );
    incidents = [incident, ...incidents];
    return incident;
  }

  @override
  Future<List<IncidentModel>> search({
    required String borrowingId,
    required int size,
  }) async {
    calls.add('search $borrowingId');
    await beforeSearch();
    return [
      for (final incident in incidents)
        if (incident.borrowingId == borrowingId) incident,
    ].take(size).toList();
  }
}
