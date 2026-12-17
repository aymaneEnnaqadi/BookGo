import 'money.dart';

enum DeliveryType {
  outbound('OUTBOUND', 'Livraison'),
  returning('RETURN', 'Retour');

  const DeliveryType(this.code, this.label);

  final String code;
  final String label;
}

/// In the order of a delivery, then its two other ends.
enum DeliveryStatus {
  pending('PENDING', "En attente d'un livreur"),
  assigned('ASSIGNED', 'Livreur affecté'),
  pickedUp('PICKED_UP', 'Livre collecté'),
  inTransit('IN_TRANSIT', 'Transport en cours'),
  delivered('DELIVERED', 'Livre livré'),
  completed('COMPLETED', 'Mission terminée'),
  cancelled('CANCELLED', 'Mission annulée'),
  failed('FAILED', 'Échec de livraison');

  const DeliveryStatus(this.code, this.label);

  final String code;
  final String label;

  /// The driver still has something to do.
  static const ongoing = {assigned, pickedUp, inTransit, delivered};

  /// What the driver sees in their history.
  static const past = {completed, failed};
}

/// The two handovers, each proved by the code of one member.
enum CodeOperation {
  pickup('PICKUP'),
  delivery('DELIVERY');

  const CodeOperation(this.code);

  final String code;
}

/// What the server shows of a mission: everything to the members and to the
/// assigned driver, a summary to the other drivers.
sealed class Mission {
  const Mission({
    required this.id,
    required this.type,
    required this.price,
    required this.status,
  });

  final String id;
  final DeliveryType type;

  /// What the borrower pays. It never changes.
  final Money price;
  final DeliveryStatus status;
}

class MissionSummary extends Mission {
  const MissionSummary({
    required super.id,
    required super.type,
    required super.price,
    required super.status,
    required this.pickupCity,
    required this.destinationCity,
  });

  /// Null when the server does not recognize a city in the address.
  final String? pickupCity;
  final String? destinationCity;
}

class Delivery extends Mission {
  const Delivery({
    required super.id,
    required super.type,
    required super.price,
    required super.status,
    required this.borrowingId,
    required this.bookTitle,
    required this.senderId,
    required this.senderName,
    required this.recipientId,
    required this.recipientName,
    required this.payerId,
    required this.driverName,
    required this.pickupAddress,
    required this.destinationAddress,
    required this.createdAt,
    required this.assignedAt,
    required this.pickedUpAt,
    required this.deliveredAt,
    required this.completedAt,
    required this.failureReason,
  });

  final String borrowingId;
  final String bookTitle;
  final String senderId;
  final String senderName;
  final String recipientId;
  final String recipientName;

  /// The borrower, who is the sender or the recipient.
  final String payerId;

  /// Null before a driver accepts.
  final String? driverName;
  final String pickupAddress;
  final String destinationAddress;
  final DateTime createdAt;
  final DateTime? assignedAt;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;
  final DateTime? completedAt;

  /// Written by the driver, only after a failure.
  final String? failureReason;

  String get payerName => payerId == senderId ? senderName : recipientName;

  /// The borrower gives the book back, and pays at the pickup.
  bool get isReturn => type == DeliveryType.returning;

  bool hasParticipant(String? userId) =>
      userId == senderId || userId == recipientId;

  /// The code that [userId] must give to the driver now. Null before a driver
  /// accepts, and after the handover.
  CodeOperation? codeFor(String? userId) => switch (status) {
    DeliveryStatus.assigned when userId == senderId => CodeOperation.pickup,
    DeliveryStatus.assigned ||
    DeliveryStatus.pickedUp ||
    DeliveryStatus.inTransit when userId == recipientId =>
      CodeOperation.delivery,
    _ => null,
  };
}
