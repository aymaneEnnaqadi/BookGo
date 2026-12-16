@TestOn('mac-os')
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:bookgo/data/models/book_model.dart';
import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_books.dart';
import '../../support/fakes.dart';
import '../../support/golden.dart';
import '../../support/pump_app.dart';

Uint8List _cover(String name) =>
    File('test/support/covers/$name.png').readAsBytesSync();

// The books of the mockups.
final _boite = bookModel(id: 'boite', coverUrl: 'boite');
final _habits = bookModel(
  id: 'habits',
  title: 'Atomic Habits',
  author: 'James Clear',
  category: 'SELF_HELP',
  condition: 'NEW',
  description: 'Lu une fois, sans annotation. Version anglaise.',
  coverUrl: 'habits',
  status: 'RESERVED',
);

BookModel _verne({String? ownerId}) => bookModel(
  id: 'verne',
  ownerId: ownerId,
  title: 'Vingt mille lieues sous les mers, édition intégrale illustrée',
  author: 'Jules Verne',
  category: 'YOUTH',
  condition: 'USED',
  description:
      "Grand format avec les gravures d'origine. La reliure est fragile.",
);

final _catalogue = [
  _boite,
  bookModel(
    id: 'habits',
    title: 'Atomic Habits',
    author: 'James Clear',
    coverUrl: 'habits',
  ),
  bookModel(
    id: 'passe',
    title: 'Le Passé simple',
    author: 'Driss Chraïbi',
    coverUrl: 'passe',
  ),
  _verne(),
];

final _library = [
  _verne(ownerId: salma.id),
  for (final (id, title, author, status) in const [
    ('habits', 'Atomic Habits', 'James Clear', 'RESERVED'),
    ('boite', 'La Boîte à merveilles', 'Ahmed Sefrioui', 'BORROWED'),
    ('passe', 'Le Passé simple', 'Driss Chraïbi', 'UNAVAILABLE'),
  ])
    bookModel(
      id: id,
      ownerId: salma.id,
      title: title,
      author: author,
      coverUrl: id,
      status: status,
    ),
];

void _golden(
  String name, {
  List<BookModel> books = const [],
  void Function(FakeBookApi api)? server,
  String? photo,
  required String route,
  GoldenSteps? steps,
  bool isAnimated = false,
}) => golden(
  name,
  signedIn: true,
  books: () {
    final api = FakeBookApi(books)
      ..onGetCover = (url) async => _cover(url.split('/').first);
    server?.call(api);
    return api;
  },
  photos: () =>
      FakePhotoPicker()..photo = photo == null ? notAPicture : _cover(photo),
  steps: (tester, container) async {
    container.read(appRouterProvider).go(route);
    await tester.pumpAndSettle();
    await steps?.call(tester, container);
  },
  isAnimated: isAnimated,
);

Future<void> _menu(WidgetTester tester, String title) async {
  await tester.tap(find.byTooltip('Actions pour $title'));
  await tester.pumpAndSettle();
}

Future<void> _choosePhoto(WidgetTester tester) async {
  await tapText(tester, 'Ajouter une photo');
  await tester.pumpAndSettle();
  await tapText(tester, 'Choisir dans la galerie');
  await tester.pumpAndSettle();
}

Future<void> _fillBook(WidgetTester tester, ProviderContainer _) async {
  await _choosePhoto(tester);
  await fill(tester, {
    'Titre': _boite.title,
    'Auteur': _boite.author,
    'Description': _boite.description,
  });
  await tapText(tester, 'Choisir une catégorie');
  await tester.pumpAndSettle();
  await tapText(tester, 'Roman');
  await tester.pumpAndSettle();
  await tapText(tester, 'Bon état');
  await tester.pumpAndSettle();
  // The top of the form, without cursor.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.ensureVisible(find.text('Ajouter un livre'));
}

Future<void> _publish(WidgetTester tester, ProviderContainer container) async {
  await _fillBook(tester, container);
  await tapText(tester, 'Publier le livre');
}

/// The end of a form that is longer than the screen.
GoldenSteps _scrolled(GoldenSteps steps) => (tester, container) async {
  await steps(tester, container);
  await tester.pumpAndSettle();
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
};

void main() {
  final never = Completer<Never>().future;
  Future<void> fail() async => throw networkError;

  const home = AppRoutes.home;
  _golden('M01-normal', route: home, books: _catalogue);
  _golden(
    'M01-chargement',
    route: home,
    server: (api) => api.beforeSearch = () => never,
  );
  _golden(
    'M01-vide',
    route: home,
    books: _catalogue,
    steps: (tester, _) async {
      // Without scrolling: the search stays visible.
      await tester.tap(find.text('Roman').hitTestable());
      await tester.enterText(
        field('Rechercher par titre ou auteur'),
        'Naguib Mahfouz',
      );
      await tester.pump(const Duration(seconds: 1));
    },
  );
  _golden('M01-catalogue-vide', route: home);
  _golden('M01-erreur', route: home, server: (api) => api.beforeSearch = fail);

  _golden(
    'M02-normal',
    route: AppRoutes.catalogueBook('boite'),
    books: [_boite],
  );
  _golden(
    'M02-mon-livre',
    route: AppRoutes.catalogueBook('verne'),
    books: [_verne(ownerId: salma.id)],
  );
  _golden(
    'M02-non-disponible',
    route: AppRoutes.catalogueBook('habits'),
    books: [_habits],
  );
  _golden(
    'M02-chargement',
    route: AppRoutes.catalogueBook('boite'),
    server: (api) => api.beforeGet = () => never,
  );
  _golden(
    'M02-erreur',
    route: AppRoutes.catalogueBook('boite'),
    server: (api) => api.beforeGet = fail,
  );
  _golden('M02-introuvable', route: AppRoutes.catalogueBook('boite'));

  const library = AppRoutes.library;
  _golden('M03-normal', route: library, books: _library);
  _golden(
    'M03-menu',
    route: library,
    books: _library,
    steps: (tester, _) => _menu(tester, _library.first.title),
  );
  _golden(
    'M03-menu-reserve',
    route: library,
    books: _library,
    steps: (tester, _) async {
      await tester.ensureVisible(find.text('Atomic Habits'));
      await tester.pumpAndSettle();
      await _menu(tester, 'Atomic Habits');
    },
  );
  _golden(
    'M03-retrait',
    route: library,
    books: _library,
    steps: (tester, _) async {
      await _menu(tester, _library.first.title);
      await tapText(tester, 'Retirer du catalogue');
    },
  );
  _golden(
    'M03-chargement',
    route: library,
    server: (api) => api.beforeSearch = () => never,
  );
  _golden('M03-vide', route: library);
  _golden(
    'M03-erreur',
    route: library,
    server: (api) => api.beforeSearch = fail,
  );

  const add = AppRoutes.addBook;
  _golden('M04-normal', route: add);
  _golden('M04-rempli', route: add, photo: 'boite', steps: _fillBook);
  _golden(
    'M04-rempli-fin',
    route: add,
    photo: 'boite',
    steps: _scrolled(_fillBook),
  );
  _golden(
    'M04-categories',
    route: add,
    steps: (tester, _) => tapText(tester, 'Choisir une catégorie'),
  );
  _golden(
    'M04-source-photo',
    route: add,
    steps: (tester, _) => tapText(tester, 'Ajouter une photo'),
  );
  _golden(
    'M04-champs-invalides',
    route: add,
    steps: (tester, _) => tapText(tester, 'Publier le livre'),
  );
  _golden(
    'M04-champs-invalides-fin',
    route: add,
    steps: _scrolled((tester, _) => tapText(tester, 'Publier le livre')),
  );
  _golden(
    'M04-photo-refusee',
    route: add,
    steps: (tester, _) => _choosePhoto(tester),
  );
  _golden(
    'M04-envoi',
    route: add,
    photo: 'boite',
    server: (api) => api.beforeSave = () => never,
    steps: _publish,
    isAnimated: true,
  );
  _golden(
    'M04-photo-non-envoyee',
    route: add,
    photo: 'boite',
    server: (api) => api.beforeSendCover = fail,
    steps: _publish,
  );
  _golden(
    'M04-modification',
    route: AppRoutes.editLibraryBook('boite'),
    books: [bookModel(id: 'boite', ownerId: salma.id, coverUrl: 'boite')],
  );

  _golden('M05-vide', route: AppRoutes.activity);
}
