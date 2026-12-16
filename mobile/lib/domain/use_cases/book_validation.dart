import 'dart:typed_data';

import '../models/book.dart';

/// Input rules of `docs/API-CONTRACTS.md` section 3, checked before sending.
/// The server checks them again.

/// Field name to error. A field without error has the value null.
Map<String, String?> validateBook(BookDraft draft) => {
  'title': _text(
    draft.title,
    max: 200,
    missing: 'Le titre est obligatoire.',
    tooLong: 'Le titre ne doit pas dépasser 200 caractères.',
  ),
  'author': _text(
    draft.author,
    max: 150,
    missing: "L'auteur est obligatoire.",
    tooLong: "L'auteur ne doit pas dépasser 150 caractères.",
  ),
  'category': draft.category == null ? 'Choisissez une catégorie.' : null,
  'condition': draft.condition == null ? "Choisissez l'état du livre." : null,
  'description': _text(
    draft.description,
    max: 1000,
    missing: 'La description est obligatoire.',
    tooLong: 'La description ne doit pas dépasser 1 000 caractères.',
  ),
};

String? _text(
  String value, {
  required int max,
  required String missing,
  required String tooLong,
}) {
  final text = value.trim();
  if (text.isEmpty) return missing;
  return text.length > max ? tooLong : null;
}

/// The first bytes of the file decide, not its name.
bool isValidPhoto(Uint8List bytes) {
  bool startsWith(List<int> signature) =>
      bytes.length > signature.length &&
      signature.indexed.every((entry) => bytes[entry.$1] == entry.$2);
  return bytes.length <= 5 * 1024 * 1024 &&
      (startsWith(const [0xFF, 0xD8, 0xFF]) ||
          startsWith(const [0x89, 0x50, 0x4E, 0x47]));
}
