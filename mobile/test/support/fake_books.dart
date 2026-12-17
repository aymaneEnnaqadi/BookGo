import 'dart:convert';
import 'dart:typed_data';

import 'package:bookgo/data/models/book_model.dart';
import 'package:bookgo/data/services/book_api.dart';
import 'package:bookgo/data/services/photo_picker.dart';
import 'package:bookgo/domain/models/app_exception.dart';

import 'fakes.dart';

/// Token of [salma], as the server would write it.
final salmaToken = tokenWithRoles(['MEMBER']);

/// After her driver application was approved.
final salmaDriverToken = tokenWithRoles(['MEMBER', 'DRIVER']);

String tokenWithRoles(List<String> roles) => [
  '{"alg":"HS256"}',
  jsonEncode({'sub': salma.id, 'roles': roles}),
  'signature',
].map((part) => base64Url.encode(utf8.encode(part))).join('.');

const youssefId = '10000000-0000-4000-8000-000000000009';

BookModel bookModel({
  String id = '20000000-0000-4000-8000-000000000001',
  String? ownerId,
  String title = 'La Boîte à merveilles',
  String author = 'Ahmed Sefrioui',
  String category = 'NOVEL',
  String condition = 'GOOD',
  String description =
      "L'enfance d'un petit garçon dans la médina de Fès. Édition de poche, "
      'quelques pages cornées.',
  String? coverUrl,
  String status = 'AVAILABLE',
}) => BookModel(
  id: id,
  ownerId: ownerId ?? youssefId,
  ownerName: ownerId == salma.id ? salma.fullName : 'Youssef Amrani',
  title: title,
  author: author,
  category: category,
  description: description,
  condition: condition,
  coverUrl: coverUrl,
  status: status,
);

const invalidCover = AppException(
  code: 'INVALID_COVER',
  message: 'La couverture doit être une image JPEG ou PNG.',
);

const notFound = AppException(
  code: AppException.notFoundCode,
  message: "Ce livre n'est plus disponible.",
);

/// Not a picture.
final notAPicture = utf8.encode('BookGo is not a picture');

/// The smallest PNG: one pixel.
final onePixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

/// Answers like Book Service, with the books of [books]. Replace a function to
/// make it fail or wait.
class FakeBookApi implements BookApi {
  FakeBookApi([List<BookModel>? books]) : books = books ?? [bookModel()];

  /// The newest first.
  List<BookModel> books;

  /// Method names and values received, in order.
  final calls = <String>[];

  Future<void> Function() beforeSearch = () async {};
  Future<void> Function() beforeGet = () async {};
  Future<void> Function() beforeSave = () async {};
  Future<void> Function() beforeSendCover = () async {};
  Future<void> Function() beforeWithdraw = () async {};
  Future<Uint8List> Function(String url) onGetCover = (_) async => onePixel;

  @override
  Future<BookPageModel> search({
    String query = '',
    String? category,
    bool isMine = false,
    required int page,
    required int size,
  }) async {
    calls.add(
      isMine ? 'library $page' : 'search "$query" ${category ?? '-'} $page',
    );
    await beforeSearch();
    final text = query.toLowerCase();
    final found = [
      for (final book in books)
        if (isMine
            ? book.ownerId == salma.id
            : book.status == 'AVAILABLE' &&
                  (category == null || book.category == category) &&
                  '${book.title}\n${book.author}'.toLowerCase().contains(text))
          book,
    ];
    return BookPageModel(
      content: found.skip(page * size).take(size).toList(),
      totalElements: found.length,
    );
  }

  @override
  Future<BookModel> getBook(String id) async {
    calls.add('getBook');
    await beforeGet();
    return books.firstWhere(
      (book) => book.id == id,
      orElse: () => throw notFound,
    );
  }

  @override
  Future<BookModel> save({
    String? id,
    required String title,
    required String author,
    required String category,
    required String description,
    required String condition,
  }) async {
    calls.add(
      '${id == null ? 'create' : 'update'} $title, $author, $category, '
      '$condition',
    );
    await beforeSave();
    final old = books.where((book) => book.id == id).firstOrNull;
    final book = bookModel(
      id: id ?? 'new-${books.length}',
      ownerId: salma.id,
      title: title,
      author: author,
      category: category,
      description: description,
      condition: condition,
      coverUrl: old?.coverUrl,
    );
    old == null ? books = [book, ...books] : _replace(book);
    return book;
  }

  @override
  Future<BookModel> sendCover(String id, Uint8List photo) async {
    calls.add('sendCover ${photo.length}');
    await beforeSendCover();
    return _change(id, coverUrl: '/books/$id/cover?v=${calls.length}');
  }

  @override
  Future<void> withdraw(String id) async {
    calls.add('withdraw');
    await beforeWithdraw();
    _change(id, status: 'UNAVAILABLE');
  }

  @override
  Future<Uint8List> getCover(String url) {
    calls.add('getCover $url');
    return onGetCover(url);
  }

  void setStatus(String id, String status) => _change(id, status: status);

  BookModel _change(String id, {String? coverUrl, String? status}) {
    final old = books.firstWhere((book) => book.id == id);
    final book = BookModel(
      id: id,
      ownerId: old.ownerId,
      ownerName: old.ownerName,
      title: old.title,
      author: old.author,
      category: old.category,
      description: old.description,
      condition: old.condition,
      coverUrl: coverUrl ?? old.coverUrl,
      status: status ?? old.status,
    );
    _replace(book);
    return book;
  }

  void _replace(BookModel changed) => books = [
    for (final book in books) book.id == changed.id ? changed : book,
  ];
}

class FakePhotoPicker implements PhotoPicker {
  /// The photo given next. Null: the user changed their mind.
  Uint8List? photo = onePixel;
  Exception? error;

  @override
  Future<Uint8List?> pick(PhotoSource source) async {
    if (error case final error?) throw error;
    return photo;
  }
}
