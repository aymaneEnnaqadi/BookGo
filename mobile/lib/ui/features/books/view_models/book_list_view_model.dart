import '../../../../data/repositories/book_repository.dart';
import '../../../../domain/models/book.dart';
import '../../../core/lists/paged_list_view_model.dart';

/// List of books, loaded again after any change of a book.
abstract class BookListViewModel extends PagedListViewModel<Book> {
  @override
  String idOf(Book item) => item.id;

  @override
  get changes => [bookChangesProvider];
}
