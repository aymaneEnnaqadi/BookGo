import 'dart:async';

import 'package:bookgo/domain/models/app_exception.dart';
import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:bookgo/ui/core/widgets/auto_direction_text.dart';
import 'package:bookgo/ui/core/widgets/book_cover.dart';
import 'package:bookgo/ui/features/books/view_models/catalogue_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_books.dart';
import '../support/fakes.dart';
import '../support/pump_app.dart';

void main() {
  late FakeBookApi books;
  late FakePhotoPicker photos;

  setUp(() {
    books = FakeBookApi([
      bookModel(id: 'mine', ownerId: salma.id, title: 'Mon livre'),
      bookModel(id: 'other', title: 'Atomic Habits', category: 'SELF_HELP'),
    ]);
    photos = FakePhotoPicker();
  });

  Future<ProviderContainer> open(WidgetTester tester, [String? route]) async {
    final container = await pumpApp(
      tester,
      books: books,
      photos: photos,
      storage: FakeTokenStorage(token: salmaToken, email: salma.email),
    );
    if (route != null) container.read(appRouterProvider).go(route);
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(field('Rechercher par titre ou auteur'), text);
    await tester.pump(CatalogueFiltersViewModel.typingPause);
    await tester.pumpAndSettle();
  }

  Future<void> fillBook(WidgetTester tester) async {
    await fill(tester, {'Titre': 'Le Passé simple', 'Auteur': 'D. Chraïbi'});
    await tap(tester, find.text('Choisir une catégorie'));
    await tap(tester, find.text('Roman'));
    await tap(tester, find.text('Bon état'));
    await fill(tester, {'Description': 'Édition de poche.'});
  }

  Future<void> choosePhoto(WidgetTester tester) async {
    await tap(tester, find.text('Ajouter une photo'));
    await tap(tester, find.text('Choisir dans la galerie'));
  }

  testWidgets('finds a book and reads its detail', (tester) async {
    await open(tester);
    await search(tester, 'habits');
    expect(find.text('Mon livre'), findsNothing);

    await tap(tester, find.byType(BookCover));
    expect(find.text('Youssef Amrani'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Développement personnel'), findsOneWidget);
    expect(find.text('Modifier'), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('habits'), findsOneWidget);
    expect(find.text('Mon livre'), findsNothing);
  });

  testWidgets('clears the filters when nothing is found', (tester) async {
    await open(tester);
    await tap(tester, find.text('Roman'));
    await search(tester, 'habits');
    expect(
      find.text('Aucun résultat pour « habits » dans Roman.'),
      findsOneWidget,
    );

    await tap(tester, find.text('Effacer les filtres'));
    expect(find.text('Atomic Habits'), findsWidgets);
    expect(find.text('habits'), findsNothing);
  });

  testWidgets('loads more books while scrolling', (tester) async {
    books.books = [
      for (var i = 0; i < 25; i++) bookModel(id: '$i', title: 'Livre $i'),
    ];
    await open(tester);
    for (var i = 0; i < 12; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pumpAndSettle();
    }
    expect(find.text('Livre 24'), findsWidgets);
    expect(books.calls, ['search "" - 0', 'search "" - 1']);
  });

  testWidgets('publishes a book with its photo', (tester) async {
    await open(tester);
    await openTab(tester, 'Bibliothèque');
    await tap(tester, find.text('Ajouter un livre'));
    await choosePhoto(tester);
    expect(find.text('Changer la photo'), findsOneWidget);
    await fillBook(tester);
    await tap(tester, find.text('Publier le livre'));

    expect(find.text('Ma bibliothèque'), findsOneWidget);
    expect(find.text('Le Passé simple'), findsOneWidget);
    expect(books.books.first.coverUrl, isNotNull);

    // The catalogue, opened before, also knows it.
    await openTab(tester, 'Accueil');
    expect(find.text('Le Passé simple'), findsWidgets);
  });

  testWidgets('sends only the photo again when it failed', (tester) async {
    books.beforeSendCover = () async => throw networkError;
    await open(tester, AppRoutes.addBook);
    await choosePhoto(tester);
    await fillBook(tester);
    await tap(tester, find.text('Publier le livre'));
    expect(find.text('Votre livre est publié'), findsOneWidget);
    expect(find.text(networkError.message), findsOneWidget);

    books.beforeSendCover = () async {};
    await tap(tester, find.text('Renvoyer la photo'));
    expect(find.text('Ma bibliothèque'), findsOneWidget);
    expect(books.calls.where((c) => c.startsWith('create')), hasLength(1));
    expect(books.books.first.coverUrl, isNotNull);
  });

  testWidgets('a photo refused by the server is replaced', (tester) async {
    books.beforeSendCover = () async => throw invalidCover;
    await open(tester, AppRoutes.addBook);
    await choosePhoto(tester);
    await fillBook(tester);
    await tap(tester, find.text('Publier le livre'));
    expect(find.text('Renvoyer la photo'), findsNothing);

    books.beforeSendCover = () async {};
    photos.photo = onePixel.sublist(0);
    await tap(tester, find.text('Changer la photo'));
    await tap(tester, find.text('Prendre une photo'));
    expect(find.text('Ma bibliothèque'), findsOneWidget);
    expect(books.books.first.coverUrl, isNotNull);
  });

  testWidgets('a book can stay without photo', (tester) async {
    books.beforeSendCover = () async => throw networkError;
    await open(tester, AppRoutes.addBook);
    await choosePhoto(tester);
    await fillBook(tester);
    await tap(tester, find.text('Publier le livre'));
    await tap(tester, find.text('Continuer sans photo'));
    expect(find.text('Le Passé simple'), findsOneWidget);
  });

  testWidgets('shows what is missing, then keeps what was typed', (
    tester,
  ) async {
    await open(tester, AppRoutes.addBook);
    await tap(tester, find.text('Publier le livre'));
    expect(find.text('Le titre est obligatoire.'), findsOneWidget);
    expect(find.text('Choisissez une catégorie.'), findsOneWidget);

    books.beforeSave = () async => throw networkError;
    await fillBook(tester);
    expect(find.text('Choisissez une catégorie.'), findsNothing);
    await tap(tester, find.text('Publier le livre'));
    expect(find.text(networkError.message), findsOneWidget);
    expect(find.text('Le Passé simple'), findsOneWidget);
  });

  testWidgets('scrolls to the first error', (tester) async {
    await open(tester, AppRoutes.addBook);
    await fillBook(tester);
    await fill(tester, {'Auteur': ''});
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -2000),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Publier le livre'));
    expect(
      find.text("L'auteur est obligatoire.").hitTestable(),
      findsOneWidget,
    );
    expect(books.calls.where((c) => c.startsWith('create')), isEmpty);
  });

  testWidgets('edits a book from its detail', (tester) async {
    await open(tester, AppRoutes.catalogueBook('mine'));
    expect(find.text('Vous'), findsOneWidget);
    await tap(tester, find.text('Modifier'));
    await fill(tester, {'Titre': 'Nouveau titre'});
    await tap(tester, find.text('Enregistrer'));

    expect(find.text('Vous'), findsOneWidget);
    expect(find.text('Nouveau titre'), findsWidgets);
    expect(
      books.calls,
      contains('update Nouveau titre, Ahmed Sefrioui, NOVEL, GOOD'),
    );
  });

  testWidgets('an edit stays open when its photo fails', (tester) async {
    await open(tester, AppRoutes.editLibraryBook('mine'));
    await choosePhoto(tester);
    final waiting = Completer<void>();
    books
      ..beforeSendCover = (() async => throw networkError)
      // The book behind the form cannot be loaded again either.
      ..beforeGet = () => waiting.future;
    await tester.ensureVisible(find.text('Enregistrer'));
    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    waiting.completeError(networkError);
    await tester.pumpAndSettle();
    expect(find.text('Vos modifications sont enregistrées'), findsOneWidget);
  });

  testWidgets('withdraws a book after a confirmation', (tester) async {
    await open(tester, AppRoutes.library);
    expect(find.text('Atomic Habits'), findsNothing);
    final menu = find.byTooltip('Actions pour Mon livre');
    await tap(tester, menu);
    await tap(tester, find.text('Retirer du catalogue'));
    await tap(tester, find.text('Annuler'));
    expect(books.calls, isNot(contains('withdraw')));

    await tap(tester, menu);
    await tap(tester, find.text('Retirer du catalogue'));
    await tap(tester, find.text('Retirer du catalogue'));
    expect(find.text('Retiré du catalogue'), findsOneWidget);
    expect(menu, findsNothing);
  });

  testWidgets('a refused withdrawal says why', (tester) async {
    books.beforeWithdraw = () async => throw const AppException(
      code: 'BOOK_UNAVAILABLE',
      message: 'Ce livre est réservé.',
    );
    await open(tester, AppRoutes.library);
    await tap(tester, find.byTooltip('Actions pour Mon livre'));
    await tap(tester, find.text('Retirer du catalogue'));
    await tap(tester, find.text('Retirer du catalogue'));
    expect(find.text('Ce livre est réservé.'), findsOneWidget);
  });

  testWidgets('a reserved book cannot be withdrawn', (tester) async {
    books.books = [
      bookModel(ownerId: salma.id, title: 'Mon livre', status: 'RESERVED'),
    ];
    await open(tester, AppRoutes.library);
    await tap(tester, find.byTooltip('Actions pour Mon livre'));
    expect(find.text('Modifier'), findsOneWidget);
    expect(find.text('Retirer du catalogue'), findsNothing);
    expect(find.textContaining('ne peut pas être retiré'), findsOneWidget);
  });

  testWidgets('a hidden book leads back to the others', (tester) async {
    await open(tester, AppRoutes.catalogueBook('unknown'));
    expect(find.text('Livre introuvable'), findsOneWidget);
    await tap(tester, find.text('Voir les autres livres'));
    expect(find.text('Trouver un livre'), findsOneWidget);
  });

  testWidgets('each tab keeps its place and Activité leads to the books', (
    tester,
  ) async {
    await open(tester);
    await search(tester, 'habits');
    await openTab(tester, 'Activité');
    expect(find.text('Aucune demande envoyée'), findsOneWidget);
    await tap(tester, find.text('Trouver un livre'));
    expect(find.text('habits'), findsOneWidget);
  });

  test('an Arabic title is written from right to left', () {
    expect(directionOf('الخبز الحافي'), TextDirection.rtl);
    expect(directionOf('« 1984 » الخبز'), TextDirection.rtl);
    expect(directionOf('Le Pain nu الخبز'), TextDirection.ltr);
    expect(directionOf('1984'), TextDirection.ltr);
  });
}
