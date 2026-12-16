import 'dart:async';

import 'package:bookgo/data/repositories/session_repository.dart';
import 'package:bookgo/data/services/book_api.dart';
import 'package:bookgo/data/services/borrowing_api.dart';
import 'package:bookgo/data/services/photo_picker.dart';
import 'package:bookgo/data/services/token_storage.dart';
import 'package:bookgo/domain/models/book.dart';
import 'package:bookgo/ui/features/books/view_models/book_detail_view_model.dart';
import 'package:bookgo/ui/features/books/view_models/book_form_view_model.dart';
import 'package:bookgo/ui/features/books/view_models/book_photo_view_model.dart';
import 'package:bookgo/ui/features/books/view_models/catalogue_view_model.dart';
import 'package:bookgo/ui/features/books/view_models/library_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_books.dart';
import '../../../support/fake_borrowings.dart';
import '../../../support/fakes.dart';

void main() {
  late FakeBookApi api;
  late FakeBorrowingApi borrowings;
  late FakePhotoPicker photos;
  late ProviderContainer container;

  setUp(() {
    api = FakeBookApi();
    borrowings = FakeBorrowingApi(api);
    photos = FakePhotoPicker();
    container = ProviderContainer(
      overrides: [
        bookApiProvider.overrideWithValue(api),
        borrowingApiProvider.overrideWithValue(borrowings),
        photoPickerProvider.overrideWithValue(photos),
        tokenStorageProvider.overrideWithValue(
          FakeTokenStorage(token: salmaToken),
        ),
      ],
    );
    addTearDown(container.dispose);
  });

  List<String> searches() =>
      api.calls.where((c) => c.startsWith('search')).toList();

  group('catalogue', () {
    setUp(() => container.listen(catalogueFiltersProvider, (_, _) {}));

    CatalogueViewModel viewModel() =>
        container.read(catalogueViewModelProvider.notifier);
    CatalogueFiltersViewModel filters() =>
        container.read(catalogueFiltersProvider.notifier);
    // The first call opens the screen.
    Future<List<String>> titles() async => [
      for (final book
          in (await (container..listen(catalogueViewModelProvider, (_, _) {}))
                  .read(catalogueViewModelProvider.future))
              .items)
        book.title,
    ];

    test('searches once when the user stops typing', () async {
      await titles();
      filters()
        ..type('at')
        ..type('atom')
        ..type(' atomic ');
      await Future<void>.delayed(CatalogueFiltersViewModel.typingPause * 1.5);
      await titles();

      expect(searches(), ['search "" - 0', 'search "atomic" - 0']);
    });

    test('combines the text and the category', () async {
      api.books = [
        bookModel(id: '1', title: 'Atomic Habits', category: 'SELF_HELP'),
        bookModel(id: '2', title: 'Atomic Design', category: 'SCIENCE'),
      ];
      filters()
        ..search('atomic')
        ..choose(BookCategory.science);
      expect(await titles(), ['Atomic Design']);

      filters().clear();
      expect(await titles(), hasLength(2));
      expect(container.read(catalogueFiltersProvider).isEmpty, isTrue);
    });

    test('ignores the late answer of the previous search', () async {
      api.books = [
        bookModel(id: '1', title: 'Ancien'),
        bookModel(id: '2', title: 'Nouveau'),
      ];
      final first = Completer<void>();
      api.beforeSearch = () => first.future;
      filters().search('ancien');
      container.listen(catalogueViewModelProvider, (_, _) {});
      expect(searches(), ['search "ancien" - 0']);
      api.beforeSearch = () async {};
      filters().search('nouveau');
      expect(await titles(), ['Nouveau']);

      first.complete();
      await Future<void>.delayed(Duration.zero);
      expect(await titles(), ['Nouveau']);
    });

    test('loads the next pages without repeating a book', () async {
      api.books = [
        for (var i = 0; i < 45; i++) bookModel(id: '$i', title: 'Livre $i'),
      ];
      expect(await titles(), hasLength(20));
      // Published by somebody else: the last book moves to the next page.
      api.books = [bookModel(id: 'new'), ...api.books];

      await viewModel().loadMore();
      expect(await titles(), hasLength(39));
      await viewModel().loadMore();
      expect((await titles()).toSet(), hasLength(45));

      await viewModel().loadMore();
      expect(searches(), hasLength(3));
    });

    test('a page that fails keeps the books and can be asked again', () async {
      api.books = [for (var i = 0; i < 30; i++) bookModel(id: '$i')];
      await titles();
      api.beforeSearch = () async => throw networkError;
      await viewModel().loadMore();
      final list = container.read(catalogueViewModelProvider).value!;
      expect(list.items, hasLength(20));
      expect(list.moreError, networkError.message);

      api.beforeSearch = () async {};
      await viewModel().loadMore();
      expect(await titles(), hasLength(30));
    });

    test('a page that comes after new filters is ignored', () async {
      api.books = [
        for (var i = 0; i < 30; i++) bookModel(id: '$i', title: 'Livre $i'),
      ];
      await titles();
      final page = Completer<void>();
      api.beforeSearch = () => page.future;
      final loading = viewModel().loadMore();
      api.beforeSearch = () async {};
      filters().search('Livre 29');
      expect(await titles(), ['Livre 29']);

      page.complete();
      await loading;
      expect(await titles(), ['Livre 29']);
    });
  });

  group('library', () {
    LibraryViewModel viewModel() =>
        container.read(libraryViewModelProvider.notifier);
    Future<List<BookStatus>> statuses() async => [
      for (final book
          in (await (container..listen(libraryViewModelProvider, (_, _) {}))
                  .read(libraryViewModelProvider.future))
              .items)
        book.status,
    ];

    test('a withdrawn book stays in the library', () async {
      api.books = [bookModel(ownerId: salma.id), bookModel(id: 'other')];
      expect(await statuses(), [BookStatus.available]);

      expect(await viewModel().withdraw(api.books.first.toDomain()), isNull);
      await Future<void>.delayed(Duration.zero);
      expect(await statuses(), [BookStatus.unavailable]);
    });

    test('a refused withdrawal shows the real status', () async {
      api.books = [bookModel(ownerId: salma.id)];
      await statuses();
      final book = api.books.first.toDomain();
      api
        ..books = [bookModel(ownerId: salma.id, status: 'RESERVED')]
        ..beforeWithdraw = () async => throw networkError;

      expect(await viewModel().withdraw(book), networkError.message);
      expect(await statuses(), [BookStatus.reserved]);
    });
  });

  group('form', () {
    const draft = BookDraft(
      title: 'Atomic Habits',
      author: 'James Clear',
      category: BookCategory.selfHelp,
      condition: BookCondition.asNew,
      description: 'Lu une fois.',
    );
    BookFormViewModel form() =>
        container.read(bookFormViewModelProvider.notifier);
    Future<void> pickPhoto() => container
        .read(bookPhotoViewModelProvider.notifier)
        .pick(PhotoSource.gallery);

    setUp(() {
      container
        ..listen(bookFormViewModelProvider, (_, _) {})
        ..listen(bookPhotoViewModelProvider, (_, _) {});
    });

    test('an incomplete book is not sent', () async {
      final isSaved = await form().save(
        const BookDraft(
          title: '',
          author: 'x',
          category: null,
          condition: null,
          description: 'x',
        ),
      );
      expect(isSaved, isFalse);
      expect(api.calls, isEmpty);
      expect(container.read(bookFormViewModelProvider).fieldErrors.keys, [
        'title',
        'category',
        'condition',
      ]);
    });

    test('publishes a book without photo', () async {
      expect(await form().save(draft), isTrue);
      expect(api.calls, ['create Atomic Habits, James Clear, SELF_HELP, NEW']);
    });

    test('sends the photo after the book', () async {
      await pickPhoto();
      expect(await form().save(draft), isTrue);
      expect(api.calls.first, startsWith('create'));
      expect(api.calls.last, startsWith('sendCover'));
      expect(form().bookWithoutPhoto, isNull);
    });

    test('sending the photo again never publishes twice', () async {
      await pickPhoto();
      api.beforeSendCover = () async => throw networkError;
      expect(await form().save(draft), isFalse);
      expect(form().bookWithoutPhoto!.title, 'Atomic Habits');
      expect(
        container.read(bookFormViewModelProvider).message,
        networkError.message,
      );

      expect(await form().resendPhoto(), isFalse);
      api.beforeSendCover = () async {};
      expect(await form().resendPhoto(), isTrue);
      expect(api.calls.where((c) => c.startsWith('create')), hasLength(1));
      expect(api.books, hasLength(2));
      expect(api.books.first.coverUrl, isNotNull);
    });

    test('a book that was not published is sent again', () async {
      await pickPhoto();
      api.beforeSave = () async => throw networkError;
      expect(await form().save(draft), isFalse);
      expect(form().bookWithoutPhoto, isNull);

      api.beforeSave = () async {};
      expect(await form().save(draft), isTrue);
      expect(api.books, hasLength(2));
    });

    test('a photo is refused before sending, and keeps the last one', () async {
      await pickPhoto();
      photos.photo = null;
      await pickPhoto();
      BookPhoto photo() => container.read(bookPhotoViewModelProvider);
      expect(photo().bytes, onePixel);

      photos.photo = notAPicture;
      await pickPhoto();
      expect(photo().bytes, onePixel);
      expect(photo().error, BookPhotoViewModel.refused);

      photos.error = const PhotoAccessDenied();
      await pickPhoto();
      expect(photo().error, BookPhotoViewModel.noAccess);
    });
  });

  test('a detail knows its owner and follows the changes', () async {
    await container.read(sessionRepositoryProvider.notifier).restore();
    api.books = [bookModel(id: 'mine', ownerId: salma.id), bookModel()];
    final provider = bookDetailViewModelProvider('mine');
    container.listen(provider, (_, _) {});

    expect((await container.read(provider.future)).isMine, isTrue);
    expect(borrowings.calls, isEmpty);
    final other = bookDetailViewModelProvider(bookModel().id);
    container.listen(other, (_, _) {});
    expect((await container.read(other.future)).isMine, isFalse);

    await api.save(
      id: 'mine',
      title: 'Nouveau titre',
      author: 'x',
      category: 'OTHER',
      description: 'x',
      condition: 'USED',
    );
    container.listen(libraryViewModelProvider, (_, _) {});
    await container
        .read(libraryViewModelProvider.notifier)
        .withdraw(api.books.first.toDomain());
    await Future<void>.delayed(Duration.zero);
    final book = (await container.read(provider.future)).book;
    expect(book.title, 'Nouveau titre');
    expect(book.status, BookStatus.unavailable);
  });
}
