import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/book_repository.dart';
import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/book.dart';
import '../../../../domain/models/result_page.dart';
import '../../../core/lists/paged_list_view_model.dart';
import 'book_list_view_model.dart';

final libraryViewModelProvider =
    AsyncNotifierProvider.autoDispose<LibraryViewModel, PagedList<Book>>(
      LibraryViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// M03.
class LibraryViewModel extends BookListViewModel {
  @override
  Future<ResultPage<Book>> fetch(int page) =>
      ref.read(bookRepositoryProvider).getOwnBooks(page: page);

  /// Returns the error to show, or null when the book is withdrawn.
  Future<String?> withdraw(Book book) async {
    try {
      await ref.read(bookRepositoryProvider).withdraw(book.id);
      return null;
    } on AppException catch (error) {
      // For example, the book was reserved since the list was loaded.
      if (ref.mounted) ref.invalidateSelf();
      return error.message;
    }
  }
}
