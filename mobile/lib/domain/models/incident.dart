enum IncidentCategory {
  bookDamaged('BOOK_DAMAGED', 'Livre abîmé'),
  bookLost('BOOK_LOST', 'Livre perdu'),
  personAbsent('PERSON_ABSENT', 'Personne absente'),
  delay('DELAY', 'Retard'),
  payment('PAYMENT', 'Problème de paiement'),
  other('OTHER', 'Autre');

  const IncidentCategory(this.code, this.label);

  final String code;
  final String label;
}

enum IncidentStatus {
  open('OPEN', 'Signalement ouvert'),
  resolved('RESOLVED', 'Signalement traité');

  const IncidentStatus(this.code, this.label);

  final String code;
  final String label;
}

/// A problem told to the administrators. Only its author and they read it.
class Incident {
  const Incident({
    required this.id,
    required this.borrowingId,
    required this.deliveryId,
    required this.category,
    required this.description,
    required this.status,
    required this.resolution,
    required this.createdAt,
  });

  final String id;
  final String borrowingId;

  /// Null when the problem concerns the borrowing only.
  final String? deliveryId;
  final IncidentCategory category;
  final String description;
  final IncidentStatus status;

  /// The answer of an administrator.
  final String? resolution;
  final DateTime createdAt;
}
