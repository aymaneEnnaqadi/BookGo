import '../../domain/models/book.dart';
import '../../domain/models/borrowing.dart';
import '../../domain/models/result_page.dart';

/// `BorrowingDto` of `docs/API-CONTRACTS.md`.
class BorrowingModel {
  const BorrowingModel({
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
    this.acceptedAt,
    this.borrowedAt,
    this.returnedAt,
    this.outboundDeliveryId,
    this.returnDeliveryId,
  });

  factory BorrowingModel.fromJson(Map<String, dynamic> json) => BorrowingModel(
    id: json['id'] as String,
    bookId: json['bookId'] as String,
    bookTitle: json['bookTitle'] as String,
    bookAuthor: json['bookAuthor'] as String,
    bookCoverUrl: json['bookCoverUrl'] as String?,
    bookStatus: json['bookStatus'] as String,
    ownerId: json['ownerId'] as String,
    ownerName: json['ownerName'] as String,
    borrowerName: json['borrowerName'] as String,
    status: json['status'] as String,
    createdAt: json['createdAt'] as String,
    acceptedAt: json['acceptedAt'] as String?,
    borrowedAt: json['borrowedAt'] as String?,
    returnedAt: json['returnedAt'] as String?,
    outboundDeliveryId: json['outboundDeliveryId'] as String?,
    returnDeliveryId: json['returnDeliveryId'] as String?,
  );

  final String id;
  final String bookId;
  final String bookTitle;
  final String bookAuthor;
  final String? bookCoverUrl;
  final String bookStatus;
  final String ownerId;
  final String ownerName;
  final String borrowerName;
  final String status;

  // Dates are in UTC.
  final String createdAt;
  final String? acceptedAt;
  final String? borrowedAt;
  final String? returnedAt;
  final String? outboundDeliveryId;
  final String? returnDeliveryId;

  Borrowing toDomain() => Borrowing(
    id: id,
    bookId: bookId,
    bookTitle: bookTitle,
    bookAuthor: bookAuthor,
    bookCoverUrl: bookCoverUrl,
    bookStatus: BookStatus.values.firstWhere(
      (value) => value.code == bookStatus,
    ),
    ownerId: ownerId,
    ownerName: ownerName,
    borrowerName: borrowerName,
    status: BorrowingStatus.values.firstWhere((value) => value.code == status),
    createdAt: _local(createdAt)!,
    acceptedAt: _local(acceptedAt),
    borrowedAt: _local(borrowedAt),
    returnedAt: _local(returnedAt),
    outboundDeliveryId: outboundDeliveryId,
    returnDeliveryId: returnDeliveryId,
  );

  static DateTime? _local(String? date) =>
      date == null ? null : DateTime.parse(date).toLocal();
}

/// Page of `BorrowingDto`.
class BorrowingPageModel {
  const BorrowingPageModel({
    required this.content,
    required this.totalElements,
  });

  factory BorrowingPageModel.fromJson(Map<String, dynamic> json) =>
      BorrowingPageModel(
        content: [
          for (final borrowing in json['content'] as List)
            BorrowingModel.fromJson(borrowing as Map<String, dynamic>),
        ],
        totalElements: json['totalElements'] as int,
      );

  final List<BorrowingModel> content;
  final int totalElements;

  ResultPage<Borrowing> toDomain() => ResultPage(
    items: [for (final borrowing in content) borrowing.toDomain()],
    total: totalElements,
  );
}
