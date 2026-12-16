import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/book_repository.dart';
import '../../../../data/repositories/borrowing_repository.dart';
import '../../../../data/repositories/session_repository.dart';
import '../../../../domain/models/book.dart';
import '../../../../domain/models/borrowing.dart';

/// A book, and what links the user to it.
@immutable
class BookDetail {
  const BookDetail({required this.book, required this.isMine, this.borrowing});

  final Book book;
  final bool isMine;

  /// Request or borrowing of the user for this book, if it is not over.
  final Borrowing? borrowing;
}

final bookDetailViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<BookDetailViewModel, BookDetail, String>(
      BookDetailViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// M02. Also read by the edit screen, which opens above the detail.
class BookDetailViewModel extends AsyncNotifier<BookDetail> {
  BookDetailViewModel(this.id);

  final String id;

  @override
  Future<BookDetail> build() async {
    ref.listen(bookChangesProvider, (_, _) => ref.invalidateSelf());
    ref.listen(borrowingChangesProvider, (_, _) => ref.invalidateSelf());
    final userId = ref.read(sessionRepositoryProvider).userId;
    final borrowings = ref.read(borrowingRepositoryProvider);
    final book = await ref.read(bookRepositoryProvider).getBook(id);
    final isMine = book.ownerId == userId;
    return BookDetail(
      book: book,
      isMine: isMine,
      borrowing: isMine ? null : await borrowings.getOwnActiveBorrowing(id),
    );
  }

  void reload() => ref.invalidateSelf();
}
