import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/book_repository.dart';
import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/book.dart';

/// The pages loaded so far.
@immutable
class BookList {
  const BookList({
    required this.books,
    required this.nextPage,
    this.isLoadingMore = false,
    this.moreError,
  });

  final List<Book> books;

  /// Null when everything is loaded.
  final int? nextPage;
  final bool isLoadingMore;

  /// The next page could not be loaded.
  final String? moreError;
}

/// List of books, loaded page by page, and again after any change of a book.
abstract class BookListViewModel extends AsyncNotifier<BookList> {
  @protected
  Future<BookPage> fetch(int page);

  @override
  Future<BookList> build() async {
    ref.listen(bookChangesProvider, (_, _) => ref.invalidateSelf());
    return _add(const [], await fetch(0), page: 0);
  }

  /// Loads the first page again. Completes when it is there, or has failed.
  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } on Exception {
      // The screen shows the error of the state.
    }
  }

  Future<void> loadMore() async {
    final list = state.value;
    final page = list?.nextPage;
    if (state.isLoading || list == null || page == null || list.isLoadingMore) {
      return;
    }
    final waiting = BookList(
      books: list.books,
      nextPage: page,
      isLoadingMore: true,
    );
    state = AsyncData(waiting);
    BookList next;
    try {
      next = _add(list.books, await fetch(page), page: page);
    } on AppException catch (error) {
      next = BookList(
        books: list.books,
        nextPage: page,
        moreError: error.message,
      );
    }
    // Another search has started since: this answer comes too late.
    if (ref.mounted && identical(state.value, waiting) && !state.isLoading) {
      state = AsyncData(next);
    }
  }

  static BookList _add(List<Book> books, BookPage answer, {required int page}) {
    final ids = {for (final book in books) book.id};
    return BookList(
      books: [
        ...books,
        // A book published in the meantime moves the others to the next page.
        for (final book in answer.books)
          if (!ids.contains(book.id)) book,
      ],
      nextPage: (page + 1) * BookRepository.pageSize < answer.total
          ? page + 1
          : null,
    );
  }
}
