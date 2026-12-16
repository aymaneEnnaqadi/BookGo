import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/book.dart';
import '../../domain/models/result_page.dart';
import '../services/book_api.dart';

final bookRepositoryProvider = Provider<BookRepository>(
  (ref) => BookRepository(
    ref.watch(bookApiProvider),
    onChanged: ref.read(bookChangesProvider.notifier).announce,
  ),
);

/// Changes when the user publishes, edits or withdraws a book, or when a
/// borrowing changes its status. The screens that show books listen to it, to
/// load them again.
final bookChangesProvider = NotifierProvider<BookChanges, int>(BookChanges.new);

class BookChanges extends Notifier<int> {
  @override
  int build() => 0;

  void announce() => state++;
}

/// Every method throws an `AppException` on failure.
class BookRepository {
  const BookRepository(this._api, {required this.onChanged});

  final BookApi _api;
  final void Function() onChanged;

  /// Books that can be borrowed, the newest first.
  Future<ResultPage<Book>> searchCatalogue({
    required String query,
    required BookCategory? category,
    required int page,
  }) async => (await _api.search(
    query: query,
    category: category?.code,
    page: page,
    size: ResultPage.size,
  )).toDomain();

  /// All the books of the user, also those withdrawn.
  Future<ResultPage<Book>> getOwnBooks({required int page}) async =>
      (await _api.search(
        isMine: true,
        page: page,
        size: ResultPage.size,
      )).toDomain();

  Future<Book> getBook(String id) async => (await _api.getBook(id)).toDomain();

  /// Publishes [draft], or changes the book [id]. The draft must be valid.
  Future<Book> save(BookDraft draft, {String? id}) async {
    final book = await _api.save(
      id: id,
      title: draft.title.trim(),
      author: draft.author.trim(),
      category: draft.category!.code,
      description: draft.description.trim(),
      condition: draft.condition!.code,
    );
    onChanged();
    return book.toDomain();
  }

  Future<void> sendCover(String id, Uint8List photo) async {
    await _api.sendCover(id, photo);
    onChanged();
  }

  Future<void> withdraw(String id) async {
    await _api.withdraw(id);
    onChanged();
  }

  Future<Uint8List> getCover(String url) => _api.getCover(url);
}
