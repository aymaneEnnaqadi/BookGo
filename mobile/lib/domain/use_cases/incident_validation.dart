import '../models/incident.dart';

/// Rules of `docs/API-CONTRACTS.md`, checked before sending.
String? validateIncidentCategory(IncidentCategory? category) =>
    category == null ? 'Choisissez un motif.' : null;

String? validateIncidentDescription(String value) {
  final description = value.trim();
  if (description.isEmpty) return 'La description est obligatoire.';
  if (description.length > 1000) {
    return 'La description ne doit pas dépasser 1000 caractères.';
  }
  return null;
}
