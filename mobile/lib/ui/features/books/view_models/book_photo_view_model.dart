import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/services/photo_picker.dart';
import '../../../../domain/use_cases/book_validation.dart';

/// Photo chosen for a book and not sent yet.
@immutable
class BookPhoto {
  const BookPhoto({this.bytes, this.error});

  final Uint8List? bytes;
  final String? error;
}

final bookPhotoViewModelProvider =
    NotifierProvider.autoDispose<BookPhotoViewModel, BookPhoto>(
      BookPhotoViewModel.new,
    );

/// M04, choice of the photo.
class BookPhotoViewModel extends Notifier<BookPhoto> {
  static const refused =
      'Cette photo ne peut pas être utilisée. Choisissez une image JPEG ou '
      'PNG de 5 Mo maximum.';
  static const noAccess =
      "BookGo n'a pas accès à vos photos. Autorisez-le dans les réglages du "
      'téléphone, puis réessayez.';

  @override
  BookPhoto build() => const BookPhoto();

  Future<void> pick(PhotoSource source) async {
    Uint8List? bytes;
    String? error;
    try {
      bytes = await ref.read(photoPickerProvider).pick(source);
      if (bytes == null) return;
      if (!isValidPhoto(bytes)) error = refused;
    } on PhotoAccessDenied {
      error = noAccess;
    } on Exception {
      error = refused;
    }
    if (!ref.mounted) return;
    // A refused photo does not replace the one already chosen.
    state = BookPhoto(bytes: error == null ? bytes : state.bytes, error: error);
  }
}
