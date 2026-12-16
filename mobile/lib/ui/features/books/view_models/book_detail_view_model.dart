import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/book_repository.dart';
import '../../../../data/repositories/session_repository.dart';
import '../../../../domain/models/book.dart';

final bookDetailViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<BookDetailViewModel, Book, String>(
      BookDetailViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// M02. Also read by the edit screen, which opens above the detail.
class BookDetailViewModel extends AsyncNotifier<Book> {
  BookDetailViewModel(this.id);

  final String id;

  @override
  Future<Book> build() {
    ref.listen(bookChangesProvider, (_, _) => ref.invalidateSelf());
    return ref.read(bookRepositoryProvider).getBook(id);
  }

  bool isMine(Book book) =>
      book.ownerId == ref.read(sessionRepositoryProvider).userId;

  void reload() => ref.invalidateSelf();
}
