import 'dart:async';

import 'package:bookgo/data/repositories/session_repository.dart';
import 'package:bookgo/data/services/book_api.dart';
import 'package:bookgo/data/services/borrowing_api.dart';
import 'package:bookgo/data/services/token_storage.dart';
import 'package:bookgo/domain/models/app_exception.dart';
import 'package:bookgo/domain/models/borrowing.dart';
import 'package:bookgo/ui/features/books/view_models/book_detail_view_model.dart';
import 'package:bookgo/ui/features/books/view_models/borrow_request_view_model.dart';
import 'package:bookgo/ui/features/books/view_models/library_view_model.dart';
import 'package:bookgo/ui/features/borrowings/view_models/borrowing_action_view_models.dart';
import 'package:bookgo/ui/features/borrowings/view_models/borrowing_detail_view_model.dart';
import 'package:bookgo/ui/features/borrowings/view_models/borrowing_list_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_books.dart';
import '../../../support/fake_borrowings.dart';
import '../../../support/fakes.dart';

void main() {
  late FakeBorrowingApi api;
  late ProviderContainer container;

  setUp(() async {
    final books = FakeBookApi([
      bookModel(id: 'mine', ownerId: salma.id),
      bookModel(id: 'other'),
    ]);
    api = FakeBorrowingApi(books, [
      borrowingModel(id: 'sent', bookId: 'other'),
      receivedModel(id: 'accepted', status: 'ACCEPTED', bookId: 'x'),
      receivedModel(),
      receivedModel(id: 'refused', status: 'REJECTED', bookId: 'x'),
      borrowingModel(id: 'cancelled', status: 'CANCELLED', bookId: 'x'),
    ]);
    container = ProviderContainer(
      overrides: [
        bookApiProvider.overrideWithValue(books),
        borrowingApiProvider.overrideWithValue(api),
        tokenStorageProvider.overrideWithValue(
          FakeTokenStorage(token: salmaToken),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sessionRepositoryProvider.notifier).restore();
  });

  group('lists', () {
    Future<List<String>> ids() async => [
      for (final borrowing
          in (await (container
                    ..listen(borrowingListViewModelProvider, (_, _) {}))
                  .read(borrowingListViewModelProvider.future))
              .items)
        borrowing.id,
    ];
    void choose(BorrowingFilter filter) =>
        container.read(borrowingFilterProvider.notifier).choose(filter);

    test('each filter shows its borrowings', () async {
      expect(await ids(), ['sent']);
      choose(BorrowingFilter.received);
      expect(await ids(), ['received', 'accepted']);
      choose(BorrowingFilter.history);
      expect(await ids(), ['refused', 'cancelled']);
    });

    test('follows the changes of borrowings and books', () async {
      choose(BorrowingFilter.received);
      await ids();
      container
        ..listen(borrowingDetailViewModelProvider('received'), (_, _) {})
        ..listen(borrowingEndViewModelProvider('received'), (_, _) {});
      await container
          .read(borrowingEndViewModelProvider('received').notifier)
          .reject();
      expect(await ids(), ['accepted']);

      // A withdrawn book refuses its requests on the server.
      api.borrowings = [];
      container.listen(libraryViewModelProvider, (_, _) {});
      await container
          .read(libraryViewModelProvider.notifier)
          .withdraw(api.books.books.first.toDomain());
      await Future<void>.delayed(Duration.zero);
      expect(await ids(), isEmpty);
    });

    test('is loaded once when the screen opens', () async {
      final answer = Completer<void>();
      api.beforeSearch = () => answer.future;
      container.listen(borrowingListViewModelProvider, (_, _) {})
        ..pause()
        ..resume();
      await Future<void>.delayed(Duration.zero);
      answer.complete();
      await container.read(borrowingListViewModelProvider.future);
      await Future<void>.delayed(Duration.zero);
      expect(api.calls, ['search outgoing 0']);
    });

    test('is loaded again when the user comes back', () async {
      final screen = container.listen(
        borrowingListViewModelProvider,
        (_, _) {},
      );
      await container.read(borrowingListViewModelProvider.future);
      screen.pause();
      api.answer('sent', 'REJECTED');
      screen.resume();
      await Future<void>.delayed(Duration.zero);
      await container.read(borrowingListViewModelProvider.future);
      expect(screen.read().value!.items, isEmpty);
    });
  });

  group('answers', () {
    Future<Borrowing> borrowing(String id) =>
        (container..listen(borrowingDetailViewModelProvider(id), (_, _) {}))
            .read(borrowingDetailViewModelProvider(id).future);
    AcceptBorrowingViewModel sheet() =>
        (container
              ..listen(acceptBorrowingViewModelProvider('received'), (_, _) {}))
            .read(acceptBorrowingViewModelProvider('received').notifier);

    test('an address is needed to accept', () async {
      await borrowing('received');
      expect(await sheet().accept(' \n'), isFalse);
      expect(
        container
            .read(acceptBorrowingViewModelProvider('received'))
            .fieldErrors[AcceptBorrowingViewModel.address],
        "L'adresse de collecte est obligatoire.",
      );
      expect(await sheet().accept('a' * 301), isFalse);
      expect(api.calls, ['get']);
    });

    test('the action ends when the new status is there', () async {
      await borrowing('received');
      final reload = Completer<void>();
      api.beforeGet = () => reload.future;
      var isOver = false;
      final accepting = sheet()
          .accept('12, rue X, Fès')
          .whenComplete(() => isOver = true);
      await Future<void>.delayed(Duration.zero);
      expect(api.calls.last, 'get');
      expect(isOver, isFalse);

      reload.complete();
      expect(await accepting, isTrue);
      expect((await borrowing('received')).status, BorrowingStatus.accepted);
    });

    test('a late answer shows the error and the real status', () async {
      await borrowing('received');
      api
        ..beforeChange = (() async => throw bookUnavailable)
        ..answer('received', 'CANCELLED');
      expect(await sheet().accept('12, rue X, Fès'), isFalse);
      expect(
        container.read(acceptBorrowingViewModelProvider('received')).message,
        bookUnavailable.message,
      );
      expect((await borrowing('received')).status, BorrowingStatus.cancelled);
    });

    test('leaving the screen does not stop the action', () async {
      final provider = borrowingEndViewModelProvider('sent');
      final screen = container.listen(provider, (_, _) {});
      final sending = Completer<void>();
      api.beforeChange = () => sending.future;
      final cancelling = container.read(provider.notifier).cancel();
      screen.close();
      await Future<void>.delayed(Duration.zero);
      sending.complete();
      expect(await cancelling, isTrue);
      expect(api.borrowings.first.status, 'CANCELLED');
    });
  });

  group('request', () {
    final provider = bookDetailViewModelProvider('other');
    Future<bool> send() =>
        (container..listen(borrowRequestViewModelProvider('other'), (_, _) {}))
            .read(borrowRequestViewModelProvider('other').notifier)
            .send();

    setUp(() {
      api.borrowings = [];
      container.listen(provider, (_, _) {});
    });

    test('the book then shows the request', () async {
      expect((await container.read(provider.future)).borrowing, isNull);
      expect(await send(), isTrue);
      expect(
        container.read(provider).value!.borrowing!.status,
        BorrowingStatus.pending,
      );
    });

    test('a book reserved meanwhile shows its new status', () async {
      await container.read(provider.future);
      api.books.setStatus('other', 'RESERVED');
      expect(await send(), isFalse);
      expect(container.read(provider).value!.book.canBeWithdrawn, isFalse);
    });

    test('without network, nothing is loaded again', () async {
      await container.read(provider.future);
      api.beforeChange = () async => throw networkError;
      expect(await send(), isFalse);
      expect(
        container.read(borrowRequestViewModelProvider('other')).errorCode,
        AppException.networkCode,
      );
      expect(api.calls, ['search book other', 'request other']);
    });
  });
}
