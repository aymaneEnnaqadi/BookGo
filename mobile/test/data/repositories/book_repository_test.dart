import 'dart:convert';
import 'dart:typed_data';

import 'package:bookgo/data/repositories/book_repository.dart';
import 'package:bookgo/data/services/api_client.dart';
import 'package:bookgo/data/services/token_storage.dart';
import 'package:bookgo/domain/models/app_exception.dart';
import 'package:bookgo/domain/models/book.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_books.dart';
import '../../support/fakes.dart';

const _book = {
  'id': '20000000-0000-4000-8000-000000000001',
  'ownerId': youssefId,
  'ownerName': 'Youssef Amrani',
  'title': 'Atomic Habits',
  'author': 'James Clear',
  'category': 'SELF_HELP',
  'description': 'Lu une fois.',
  'condition': 'NEW',
  'coverUrl': null,
  'status': 'RESERVED',
};

/// Replaces the network below dio, with the answers of the API contract.
class _Server implements HttpClientAdapter {
  int status = 200;
  Object answer = _book;
  late RequestOptions request;
  late String body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    final bytes = [
      if (requestStream != null)
        for (final part in await requestStream.toList()) ...part,
    ];
    body = utf8.decode(bytes, allowMalformed: true);
    final answer = this.answer;
    if (answer is Uint8List) return ResponseBody.fromBytes(answer, status);
    return ResponseBody.fromString(
      jsonEncode(answer),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _Server server;
  late ProviderContainer container;

  BookRepository books() => container.read(bookRepositoryProvider);

  setUp(() {
    server = _Server();
    container = ProviderContainer(
      overrides: [
        tokenStorageProvider.overrideWithValue(FakeTokenStorage(token: 'jwt')),
      ],
    );
    addTearDown(container.dispose);
    container.read(dioProvider).httpClientAdapter = server;
  });

  const draft = BookDraft(
    title: ' Atomic Habits ',
    author: 'James Clear',
    category: BookCategory.selfHelp,
    condition: BookCondition.asNew,
    description: 'Lu une fois.\n',
  );

  test('reads every field of a book', () async {
    final book = await books().getBook('abc');

    expect(server.request.path, '/books/abc');
    expect(server.request.headers['Authorization'], 'Bearer jwt');
    expect(book.title, 'Atomic Habits');
    expect(book.ownerName, 'Youssef Amrani');
    expect(book.category, BookCategory.selfHelp);
    expect(book.condition, BookCondition.asNew);
    expect(book.status, BookStatus.reserved);
    expect(book.coverUrl, isNull);
    expect(book.canBeWithdrawn, isFalse);
  });

  test('searches the catalogue with the filters', () async {
    server.answer = {
      'content': [_book],
      'page': 1,
      'size': 20,
      'totalElements': 21,
    };
    final page = await books().searchCatalogue(
      query: 'habits & co',
      category: BookCategory.selfHelp,
      page: 1,
    );

    expect(server.request.uri.queryParameters, {
      'q': 'habits & co',
      'category': 'SELF_HELP',
      'page': '1',
      'size': '20',
    });
    expect(page.books.single.title, 'Atomic Habits');
    expect(page.total, 21);

    await books().searchCatalogue(query: '', category: null, page: 0);
    expect(server.request.uri.queryParameters, {'page': '0', 'size': '20'});
    await books().getOwnBooks(page: 0);
    expect(server.request.uri.queryParameters['owner'], 'me');
  });

  test('publishes and edits without the spaces around', () async {
    await books().save(draft);
    expect(server.request.method, 'POST');
    expect(server.request.path, '/books');
    expect(jsonDecode(server.body), {
      'title': 'Atomic Habits',
      'author': 'James Clear',
      'category': 'SELF_HELP',
      'description': 'Lu une fois.',
      'condition': 'NEW',
    });

    await books().save(draft, id: 'abc');
    expect(server.request.method, 'PUT');
    expect(server.request.path, '/books/abc');
  });

  test('sends the photo in the field of the contract', () async {
    await books().sendCover('abc', onePixel);

    expect(server.request.path, '/books/abc/cover');
    expect(server.request.method, 'PUT');
    expect(
      server.request.headers[Headers.contentTypeHeader],
      startsWith('multipart/form-data; boundary='),
    );
    expect(server.body, contains('name="file"; filename="cover"'));
  });

  test('reads the photo as bytes', () async {
    server.answer = onePixel;
    expect(await books().getCover('/books/abc/cover?v=1'), onePixel);
    expect(server.request.uri.path, endsWith('/api/v1/books/abc/cover'));
    expect(server.request.uri.query, 'v=1');
  });

  test('a refused photo keeps the message of the server', () async {
    server
      ..status = 400
      ..answer = {'code': 'INVALID_COVER', 'message': 'Image refusée.'};
    await expectLater(
      books().sendCover('abc', onePixel),
      throwsA(
        isA<AppException>()
            .having((e) => e.code, 'code', 'INVALID_COVER')
            .having((e) => e.message, 'message', 'Image refusée.'),
      ),
    );
  });

  test('only successful changes are announced', () async {
    int changes() => container.read(bookChangesProvider);
    await books().save(draft);
    await books().sendCover('abc', onePixel);
    await books().withdraw('abc');
    await books().getBook('abc');
    expect(changes(), 3);

    server.status = 409;
    await expectLater(books().withdraw('abc'), throwsA(isA<AppException>()));
    expect(changes(), 3);
  });
}
