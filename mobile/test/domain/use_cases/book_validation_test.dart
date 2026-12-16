import 'dart:typed_data';

import 'package:bookgo/domain/models/book.dart';
import 'package:bookgo/domain/use_cases/book_validation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_books.dart';

void main() {
  List<String> invalid({
    String title = 't',
    String author = 'a',
    BookCategory? category = BookCategory.other,
    BookCondition? condition = BookCondition.good,
    String description = 'd',
  }) => [
    for (final MapEntry(:key, :value) in validateBook(
      BookDraft(
        title: title,
        author: author,
        category: category,
        condition: condition,
        description: description,
      ),
    ).entries)
      if (value != null) key,
  ];

  test('every field is required', () {
    expect(invalid(), isEmpty);
    expect(
      invalid(
        title: ' ',
        author: '',
        category: null,
        condition: null,
        description: '\n',
      ),
      ['title', 'author', 'category', 'condition', 'description'],
    );
  });

  test('texts have the lengths of the contract', () {
    expect(
      invalid(title: 'x' * 200, author: 'x' * 150, description: 'x' * 1000),
      isEmpty,
    );
    expect(
      invalid(title: 'x' * 201, author: 'x' * 151, description: 'x' * 1001),
      ['title', 'author', 'description'],
    );
  });

  test('a photo is a JPEG or a PNG of 5 MB at most', () {
    Uint8List jpeg(int length) =>
        Uint8List(length)..setAll(0, const [0xFF, 0xD8, 0xFF]);
    const limit = 5 * 1024 * 1024;

    expect(isValidPhoto(onePixel), isTrue);
    expect(isValidPhoto(jpeg(limit)), isTrue);
    expect(isValidPhoto(jpeg(limit + 1)), isFalse);
    expect(isValidPhoto(Uint8List(0)), isFalse);
    expect(isValidPhoto(Uint8List.fromList('GIF89a…'.codeUnits)), isFalse);
  });
}
