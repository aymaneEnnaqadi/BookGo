import 'book.dart';
import 'delivery.dart';

enum BorrowingStatus {
  pending('PENDING', 'En attente de réponse'),
  accepted('ACCEPTED', 'Demande acceptée'),
  rejected('REJECTED', 'Demande refusée'),
  borrowed('BORROWED', 'Livre emprunté'),
  returning('RETURNING', 'Retour en cours'),
  completed('COMPLETED', 'Livre restitué'),
  cancelled('CANCELLED', 'Emprunt annulé');

  const BorrowingStatus(this.code, this.label);

  final String code;
  final String label;

  static const active = {pending, accepted, borrowed, returning};
  static const ended = {rejected, completed, cancelled};
}

/// Side of the user in the borrowings to list.
enum BorrowingScope { all, incoming, outgoing }

class Borrowing {
  const Borrowing({
    required this.id,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    required this.bookCoverUrl,
    required this.bookStatus,
    required this.ownerId,
    required this.ownerName,
    required this.borrowerName,
    required this.status,
    required this.createdAt,
    required this.acceptedAt,
    required this.borrowedAt,
    required this.returnedAt,
    required this.outboundDeliveryId,
    required this.returnDeliveryId,
  });

  final String id;
  final String bookId;
  final String bookTitle;
  final String bookAuthor;
  final String? bookCoverUrl;

  /// Status of the book now. Another request can have reserved it.
  final BookStatus bookStatus;
  final String ownerId;
  final String ownerName;
  final String borrowerName;
  final BorrowingStatus status;

  /// Date of the request.
  final DateTime createdAt;
  final DateTime? acceptedAt;

  /// The borrower received the book.
  final DateTime? borrowedAt;

  /// The owner received the book back.
  final DateTime? returnedAt;

  /// Delivery to the borrower, null until it is organized.
  final String? outboundDeliveryId;

  /// Delivery back to the owner, null until it is organized.
  final String? returnDeliveryId;

  bool get hasDelivery => outboundDeliveryId != null;

  bool get hasReturn => returnDeliveryId != null;

  String? deliveryIdOf(DeliveryType type) => switch (type) {
    DeliveryType.outbound => outboundDeliveryId,
    DeliveryType.returning => returnDeliveryId,
  };

  /// The borrower has the book and has not organized its return yet.
  bool get canBeReturned => status == BorrowingStatus.borrowed && !hasReturn;

  bool get isPending => status == BorrowingStatus.pending;

  /// The owner can accept only while nobody else has the book.
  bool get canBeAccepted => isPending && bookStatus == BookStatus.available;

  /// The borrowing is accepted, and nothing is organized yet.
  bool get canBeReleased => status == BorrowingStatus.accepted && !hasDelivery;
}
