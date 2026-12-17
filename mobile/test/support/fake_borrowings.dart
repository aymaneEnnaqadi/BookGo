import 'package:bookgo/data/models/borrowing_model.dart';
import 'package:bookgo/data/services/borrowing_api.dart';
import 'package:bookgo/domain/models/app_exception.dart';

import 'fake_books.dart';
import 'fakes.dart';

BorrowingModel borrowingModel({
  String id = '30000000-0000-4000-8000-000000000001',
  String bookId = '20000000-0000-4000-8000-000000000001',
  String bookTitle = 'La Boîte à merveilles',
  String bookAuthor = 'Ahmed Sefrioui',
  String? bookCoverUrl,
  String bookStatus = 'AVAILABLE',
  String ownerId = youssefId,
  String ownerName = 'Youssef Amrani',
  String borrowerName = 'Salma Bennani',
  String status = 'PENDING',
  // Noon, so that the day is the same in the time zone of any computer.
  String createdAt = '2026-12-14T12:00:00Z',
  String? acceptedAt,
  String? borrowedAt,
  String? returnedAt,
  String? outboundDeliveryId,
  String? returnDeliveryId,
}) => BorrowingModel(
  id: id,
  bookId: bookId,
  bookTitle: bookTitle,
  bookAuthor: bookAuthor,
  bookCoverUrl: bookCoverUrl,
  bookStatus: bookStatus,
  ownerId: ownerId,
  ownerName: ownerName,
  borrowerName: borrowerName,
  status: status,
  createdAt: createdAt,
  acceptedAt: acceptedAt,
  borrowedAt: borrowedAt,
  returnedAt: returnedAt,
  outboundDeliveryId: outboundDeliveryId,
  returnDeliveryId: returnDeliveryId,
);

const _keep = Object();

extension BorrowingModelCopy on BorrowingModel {
  /// The same borrowing, with the values given.
  BorrowingModel copy({
    String? status,
    String? bookStatus,
    Object? acceptedAt = _keep,
    Object? borrowedAt = _keep,
    Object? returnedAt = _keep,
    Object? outboundDeliveryId = _keep,
    Object? returnDeliveryId = _keep,
  }) {
    T? or<T>(Object? value, T? old) =>
        identical(value, _keep) ? old : value as T?;
    return borrowingModel(
      id: id,
      bookId: bookId,
      bookTitle: bookTitle,
      bookAuthor: bookAuthor,
      bookCoverUrl: bookCoverUrl,
      bookStatus: bookStatus ?? this.bookStatus,
      ownerId: ownerId,
      ownerName: ownerName,
      borrowerName: borrowerName,
      status: status ?? this.status,
      createdAt: createdAt,
      acceptedAt: or(acceptedAt, this.acceptedAt),
      borrowedAt: or(borrowedAt, this.borrowedAt),
      returnedAt: or(returnedAt, this.returnedAt),
      outboundDeliveryId: or(outboundDeliveryId, this.outboundDeliveryId),
      returnDeliveryId: or(returnDeliveryId, this.returnDeliveryId),
    );
  }
}

/// Request of Karim for a book of [salma].
BorrowingModel receivedModel({
  String id = 'received',
  String bookId = 'mine',
  String bookTitle = 'Atomic Habits',
  String bookAuthor = 'James Clear',
  String? bookCoverUrl,
  String bookStatus = 'AVAILABLE',
  String borrowerName = 'Karim Alaoui',
  String status = 'PENDING',
  String? acceptedAt,
  String? borrowedAt,
  String? returnedAt,
  String? outboundDeliveryId,
  String? returnDeliveryId,
}) => borrowingModel(
  id: id,
  bookId: bookId,
  bookTitle: bookTitle,
  bookAuthor: bookAuthor,
  bookCoverUrl: bookCoverUrl,
  bookStatus: bookStatus,
  ownerId: salma.id,
  ownerName: salma.fullName,
  borrowerName: borrowerName,
  status: status,
  acceptedAt: acceptedAt,
  borrowedAt: borrowedAt,
  returnedAt: returnedAt,
  outboundDeliveryId: outboundDeliveryId,
  returnDeliveryId: returnDeliveryId,
);

const bookUnavailable = AppException(
  code: 'BOOK_UNAVAILABLE',
  message: 'Ce livre est réservé ou emprunté en ce moment.',
);

const borrowingNotFound = AppException(
  code: AppException.notFoundCode,
  message: 'Cet emprunt est introuvable.',
);

/// Answers like Book Service to [salma]. An accepted or cancelled borrowing
/// also changes the book in [books].
class FakeBorrowingApi implements BorrowingApi {
  FakeBorrowingApi(this.books, [List<BorrowingModel>? borrowings])
    : borrowings = borrowings ?? [];

  final FakeBookApi books;

  /// The newest first.
  List<BorrowingModel> borrowings;

  /// Method names and values received, in order.
  final calls = <String>[];

  Future<void> Function() beforeSearch = () async {};
  Future<void> Function() beforeGet = () async {};

  /// Before a request, an answer or a cancellation.
  Future<void> Function() beforeChange = () async {};

  @override
  Future<BorrowingPageModel> search({
    required String scope,
    required List<String> statuses,
    String? bookId,
    required int page,
    required int size,
  }) async {
    calls.add(bookId == null ? 'search $scope $page' : 'search book $bookId');
    await beforeSearch();
    final found = [
      for (final borrowing in borrowings)
        if (statuses.contains(borrowing.status) &&
            (bookId == null || borrowing.bookId == bookId) &&
            (scope == 'all' ||
                (scope == 'incoming') == (borrowing.ownerId == salma.id)))
          borrowing,
    ];
    if (scope == 'incoming') {
      final pending = found.where((b) => b.status == 'PENDING').toList();
      found
        ..removeWhere(pending.contains)
        ..insertAll(0, pending);
    }
    return BorrowingPageModel(
      content: found.skip(page * size).take(size).toList(),
      totalElements: found.length,
    );
  }

  @override
  Future<BorrowingModel> getBorrowing(String id) async {
    calls.add('get');
    await beforeGet();
    return _find(id);
  }

  @override
  Future<void> request(String bookId) async {
    calls.add('request $bookId');
    await beforeChange();
    final book = books.books.firstWhere((book) => book.id == bookId);
    if (book.status != 'AVAILABLE') throw bookUnavailable;
    borrowings = [
      borrowingModel(
        id: 'new-${borrowings.length}',
        bookId: bookId,
        bookTitle: book.title,
        bookAuthor: book.author,
      ),
      ...borrowings,
    ];
  }

  @override
  Future<void> accept(String id, {required String ownerPickupAddress}) async {
    calls.add('accept $ownerPickupAddress');
    await beforeChange();
    answer(id, 'ACCEPTED', bookStatus: 'RESERVED');
  }

  @override
  Future<void> reject(String id) async {
    calls.add('reject');
    await beforeChange();
    answer(id, 'REJECTED');
  }

  @override
  Future<void> cancel(String id) async {
    calls.add('cancel');
    await beforeChange();
    answer(id, 'CANCELLED', bookStatus: 'AVAILABLE');
  }

  BorrowingModel _find(String id) => borrowings.firstWhere(
    (borrowing) => borrowing.id == id,
    orElse: () => throw borrowingNotFound,
  );

  /// Delivery Service has reserved a delivery for the borrowing. A return
  /// also starts it.
  void link(String id, String deliveryId, {bool isReturn = false}) => _change(
    id,
    (old) => isReturn
        ? old.copy(status: 'RETURNING', returnDeliveryId: deliveryId)
        : old.copy(outboundDeliveryId: deliveryId),
  );

  /// Delivery Service has cancelled a delivery without a driver.
  void unlink(String id, {bool isReturn = false}) => _change(
    id,
    (old) => isReturn
        ? old.copy(status: 'BORROWED', returnDeliveryId: null)
        : old.copy(outboundDeliveryId: null),
  );

  void _change(String id, BorrowingModel Function(BorrowingModel) change) {
    _find(id);
    borrowings = [
      for (final borrowing in borrowings)
        borrowing.id == id ? change(borrowing) : borrowing,
    ];
  }

  /// Changes a borrowing, also in place of another member.
  void answer(String id, String status, {String? bookStatus}) {
    final old = _find(id);
    final bookId = old.bookId;
    if (bookStatus != null && books.books.any((book) => book.id == bookId)) {
      books.setStatus(bookId, bookStatus);
    }
    borrowings = [
      for (final borrowing in borrowings)
        borrowing.bookId != bookId
            ? borrowing
            : borrowing.copy(
                bookStatus: bookStatus,
                status: borrowing.id == id ? status : null,
                acceptedAt: borrowing.id == id && status == 'ACCEPTED'
                    ? '2026-12-15T12:00:00Z'
                    : borrowing.acceptedAt,
              ),
    ];
  }
}
