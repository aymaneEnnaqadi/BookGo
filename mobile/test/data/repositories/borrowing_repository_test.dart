import 'dart:convert';

import 'package:bookgo/data/repositories/book_repository.dart';
import 'package:bookgo/data/repositories/borrowing_repository.dart';
import 'package:bookgo/data/services/api_client.dart';
import 'package:bookgo/data/services/token_storage.dart';
import 'package:bookgo/domain/models/app_exception.dart';
import 'package:bookgo/domain/models/book.dart';
import 'package:bookgo/domain/models/borrowing.dart';
import 'package:bookgo/domain/models/delivery.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_books.dart';
import '../../support/fake_server.dart';
import '../../support/fakes.dart';

const _borrowing = {
  'id': '30000000-0000-4000-8000-000000000001',
  'bookId': '20000000-0000-4000-8000-000000000001',
  'bookTitle': 'Atomic Habits',
  'bookAuthor': 'James Clear',
  'bookCoverUrl': null,
  'bookStatus': 'RESERVED',
  'ownerId': youssefId,
  'ownerName': 'Youssef Amrani',
  'borrowerId': '10000000-0000-4000-8000-000000000001',
  'borrowerName': 'Salma Bennani',
  'status': 'ACCEPTED',
  'createdAt': '2026-12-14T12:00:00.123456Z',
  'acceptedAt': '2026-12-15T12:00:00Z',
  'borrowedAt': null,
  'returnedAt': null,
  'outboundDeliveryId': null,
  'returnDeliveryId': null,
};

const _page = {
  'content': [_borrowing],
  'page': 0,
  'size': 20,
  'totalElements': 21,
};

void main() {
  late FakeServer server;
  late ProviderContainer container;

  BorrowingRepository borrowings() =>
      container.read(borrowingRepositoryProvider);
  (int, int) changes() => (
    container.read(borrowingChangesProvider),
    container.read(bookChangesProvider),
  );

  setUp(() {
    server = FakeServer(_borrowing);
    container = ProviderContainer(
      overrides: [
        tokenStorageProvider.overrideWithValue(FakeTokenStorage(token: 'jwt')),
      ],
    );
    addTearDown(container.dispose);
    container.read(dioProvider).httpClientAdapter = server;
  });

  test('reads every field of a borrowing', () async {
    final borrowing = await borrowings().getBorrowing('abc');

    expect(server.request.path, '/borrowings/abc');
    expect(borrowing.bookTitle, 'Atomic Habits');
    expect(borrowing.bookStatus, BookStatus.reserved);
    expect(borrowing.ownerName, 'Youssef Amrani');
    expect(borrowing.borrowerName, 'Salma Bennani');
    expect(borrowing.status, BorrowingStatus.accepted);
    expect(borrowing.createdAt.isUtc, isFalse);
    expect(
      borrowing.acceptedAt!.isAtSameMomentAs(DateTime.utc(2026, 12, 15, 12)),
      isTrue,
    );
    expect(borrowing.returnedAt, isNull);
    expect(borrowing.canBeReleased, isTrue);

    server.answer = {..._borrowing, 'outboundDeliveryId': 'x'};
    expect((await borrowings().getBorrowing('abc')).canBeReleased, isFalse);
  });

  test('reads the return of a borrowed book', () async {
    server.answer = {..._borrowing, 'status': 'BORROWED'};
    expect((await borrowings().getBorrowing('abc')).canBeReturned, isTrue);

    server.answer = {
      ..._borrowing,
      'status': 'BORROWED',
      'outboundDeliveryId': 'x',
      'returnDeliveryId': 'y',
    };
    final borrowing = await borrowings().getBorrowing('abc');
    expect(borrowing.canBeReturned, isFalse);
    expect(borrowing.deliveryIdOf(DeliveryType.outbound), 'x');
    expect(borrowing.deliveryIdOf(DeliveryType.returning), 'y');
  });

  test('lists with a repeated status', () async {
    server.answer = _page;
    final page = await borrowings().getBorrowings(
      scope: BorrowingScope.incoming,
      statuses: BorrowingStatus.ended,
      page: 1,
    );

    expect(server.request.uri.path, endsWith('/borrowings'));
    expect(server.request.uri.queryParametersAll, {
      'scope': ['incoming'],
      'status': ['REJECTED', 'COMPLETED', 'CANCELLED'],
      'page': ['1'],
      'size': ['20'],
    });
    expect(page.items.single.bookTitle, 'Atomic Habits');
    expect(page.total, 21);
  });

  test('finds the own borrowing of a book', () async {
    server.answer = _page;
    expect(await borrowings().getOwnActiveBorrowing('abc'), isNotNull);
    expect(server.request.uri.queryParametersAll, {
      'scope': ['outgoing'],
      'status': ['PENDING', 'ACCEPTED', 'BORROWED', 'RETURNING'],
      'bookId': ['abc'],
      'page': ['0'],
      'size': ['1'],
    });

    server.answer = {..._page, 'content': const <Object>[]};
    expect(await borrowings().getOwnActiveBorrowing('abc'), isNull);
  });

  test('sends each action to its route, and announces it', () async {
    await borrowings().request('abc');
    expect(server.request.method, 'POST');
    expect(server.request.path, '/borrowings');
    expect(jsonDecode(server.body), {'bookId': 'abc'});
    expect(changes(), (1, 0));

    await borrowings().accept('abc', pickupAddress: ' 12, rue X, Fès\n');
    expect(server.request.method, 'PATCH');
    expect(server.request.path, '/borrowings/abc/accept');
    expect(jsonDecode(server.body), {'ownerPickupAddress': '12, rue X, Fès'});
    expect(changes(), (2, 1));

    await borrowings().reject('abc');
    expect(server.request.method, 'PATCH');
    expect(server.request.path, '/borrowings/abc/reject');
    expect(changes(), (3, 1));

    await borrowings().cancel('abc');
    expect(server.request.method, 'PATCH');
    expect(server.request.path, '/borrowings/abc/cancel');
    expect(changes(), (4, 2));
  });

  test('a refusal is announced only when the screen is out of date', () async {
    server
      ..status = 403
      ..answer = {'code': 'ACCOUNT_INACTIVE', 'message': 'Compte suspendu.'};
    await expectLater(
      borrowings().request('abc'),
      throwsA(isA<AppException>()),
    );
    expect(changes(), (0, 0));

    server
      ..status = 409
      ..answer = {'code': 'BOOK_UNAVAILABLE', 'message': 'Livre réservé.'};
    await expectLater(
      borrowings().request('abc'),
      throwsA(
        isA<AppException>().having(
          (e) => e.message,
          'message',
          'Livre réservé.',
        ),
      ),
    );
    expect(changes(), (1, 1));
  });
}
