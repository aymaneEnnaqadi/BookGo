import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/book_repository.dart';
import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/book.dart';
import '../../../../domain/use_cases/book_validation.dart';
import '../../../core/forms/form_view_model.dart';
import 'book_photo_view_model.dart';

final bookFormViewModelProvider =
    NotifierProvider.autoDispose<BookFormViewModel, FormStatus>(
      BookFormViewModel.new,
    );

/// M04. The book is saved first, then its photo is sent.
class BookFormViewModel extends FormViewModel {
  static const invalidCover = 'INVALID_COVER';

  Book? _bookWithoutPhoto;

  /// Set when the book is saved but its photo could not be sent. Only the photo
  /// is sent again, so a book is never published twice.
  Book? get bookWithoutPhoto => _bookWithoutPhoto;

  /// Publishes a book, or changes the book [id]. Returns true when the book
  /// and its photo are saved.
  Future<bool> save(BookDraft draft, {String? id}) => submit(
    errors: validateBook(draft),
    send: () async {
      // Read now: the user can leave the screen before the end.
      final books = ref.read(bookRepositoryProvider);
      final photo = ref.read(bookPhotoViewModelProvider).bytes;
      final book = await books.save(draft, id: id);
      if (photo == null) return;
      try {
        await books.sendCover(book.id, photo);
      } on AppException {
        _bookWithoutPhoto = book;
        rethrow;
      }
    },
  );

  Future<bool> resendPhoto() => submit(
    errors: const {},
    send: () => ref
        .read(bookRepositoryProvider)
        .sendCover(
          _bookWithoutPhoto!.id,
          ref.read(bookPhotoViewModelProvider).bytes!,
        ),
  );
}
