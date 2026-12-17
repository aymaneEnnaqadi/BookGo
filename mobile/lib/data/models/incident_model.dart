import '../../domain/models/incident.dart';

/// `IncidentDto` of `docs/API-CONTRACTS.md`.
class IncidentModel {
  const IncidentModel({
    required this.id,
    required this.borrowingId,
    this.deliveryId,
    required this.category,
    required this.description,
    required this.status,
    this.resolution,
    required this.createdAt,
  });

  factory IncidentModel.fromJson(Map<String, dynamic> json) => IncidentModel(
    id: json['id'] as String,
    borrowingId: json['borrowingId'] as String,
    deliveryId: json['deliveryId'] as String?,
    category: json['category'] as String,
    description: json['description'] as String,
    status: json['status'] as String,
    resolution: json['resolution'] as String?,
    createdAt: json['createdAt'] as String,
  );

  final String id;
  final String borrowingId;
  final String? deliveryId;
  final String category;
  final String description;
  final String status;
  final String? resolution;

  /// In UTC.
  final String createdAt;

  Incident toDomain() => Incident(
    id: id,
    borrowingId: borrowingId,
    deliveryId: deliveryId,
    category: IncidentCategory.values.firstWhere(
      (value) => value.code == category,
    ),
    description: description,
    status: IncidentStatus.values.firstWhere((value) => value.code == status),
    resolution: resolution,
    createdAt: DateTime.parse(createdAt).toLocal(),
  );
}
