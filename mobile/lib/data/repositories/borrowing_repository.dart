import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/app_exception.dart';
import '../../domain/models/borrowing.dart';
import '../../domain/models/result_page.dart';
import '../services/borrowing_api.dart';
import 'book_repository.dart';

final borrowingRepositoryProvider = Provider<BorrowingRepository>(
  (ref) => BorrowingRepository(
    ref.watch(borrowingApiProvider),
    onChanged: ref.read(borrowingChangesProvider.notifier).announce,
    onBooksChanged: ref.read(bookChangesProvider.notifier).announce,
  ),
);

/// Changes when the user changes a borrowing or organizes its delivery, or
/// learns that another member did. The screens that show borrowings listen to it, to load them again.
final borrowingChangesProvider = NotifierProvider<BorrowingChanges, int>(
  BorrowingChanges.new,
);

class BorrowingChanges extends Notifier<int> {
  @override
  int build() => 0;

  void announce() => state++;
}

/// Every method throws an `AppException` on failure.
class BorrowingRepository {
  const BorrowingRepository(
    this._api, {
    required this.onChanged,
    required this.onBooksChanged,
  });

  /// The server refused because what the screen shows is out of date.
  static const _outOfDate = {
    'BOOK_UNAVAILABLE',
    'INVALID_BORROWING_STATE',
    AppException.notFoundCode,
  };

  final BorrowingApi _api;
  final void Function() onChanged;
  final void Function() onBooksChanged;

  /// The newest first. Incoming requests without answer come before the others.
  Future<ResultPage<Borrowing>> getBorrowings({
    required BorrowingScope scope,
    required Set<BorrowingStatus> statuses,
    required int page,
  }) async => (await _api.search(
    scope: scope.name,
    statuses: [for (final status in statuses) status.code],
    page: page,
    size: ResultPage.size,
  )).toDomain();

  /// The request or the borrowing of the user for a book of another member.
  Future<Borrowing?> getOwnActiveBorrowing(String bookId) async {
    final answer = await _api.search(
      scope: BorrowingScope.outgoing.name,
      statuses: [for (final status in BorrowingStatus.active) status.code],
      bookId: bookId,
      page: 0,
      size: 1,
    );
    return answer.toDomain().items.firstOrNull;
  }

  Future<Borrowing> getBorrowing(String id) async =>
      (await _api.getBorrowing(id)).toDomain();

  /// Asks the owner for a book. Asking twice keeps the first request.
  Future<void> request(String bookId) =>
      _change(() => _api.request(bookId), changesBook: false);

  /// Reserves the book. [pickupAddress] must be valid.
  Future<void> accept(String id, {required String pickupAddress}) => _change(
    () => _api.accept(id, ownerPickupAddress: pickupAddress.trim()),
    changesBook: true,
  );

  Future<void> reject(String id) =>
      _change(() => _api.reject(id), changesBook: false);

  /// Cancels a request, or an accepted borrowing, which releases the book.
  Future<void> cancel(String id) =>
      _change(() => _api.cancel(id), changesBook: true);

  Future<void> _change(
    Future<void> Function() call, {
    required bool changesBook,
  }) async {
    try {
      await call();
    } on AppException catch (error) {
      if (_outOfDate.contains(error.code)) _announce(changesBook: true);
      rethrow;
    }
    _announce(changesBook: changesBook);
  }

  void _announce({required bool changesBook}) {
    onChanged();
    if (changesBook) onBooksChanged();
  }
}
