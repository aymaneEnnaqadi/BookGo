import 'package:bookgo/ui/core/format/dates.dart';
import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_books.dart';
import '../support/fake_borrowings.dart';
import '../support/fakes.dart';
import '../support/pump_app.dart';

void main() {
  late FakeBorrowingApi api;

  setUp(() {
    api = FakeBorrowingApi(
      FakeBookApi([
        bookModel(id: 'mine', ownerId: salma.id, title: 'Atomic Habits'),
        bookModel(id: 'other'),
      ]),
    );
  });

  Future<ProviderContainer> open(WidgetTester tester, [String? route]) async {
    final container = await pumpApp(
      tester,
      borrowings: api,
      storage: FakeTokenStorage(token: salmaToken, email: salma.email),
    );
    if (route != null) container.read(appRouterProvider).go(route);
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final finder = find.text(text).last;
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('asks for a book, then cancels the request', (tester) async {
    await open(tester, AppRoutes.catalogueBook('other'));
    await tap(tester, "Demander l'emprunt");
    expect(
      find.text('Vous avez demandé ce livre. Youssef Amrani doit répondre.'),
      findsOneWidget,
    );
    expect(find.text("Demander l'emprunt"), findsNothing);

    await tap(tester, 'Voir ma demande');
    expect(find.text('Youssef Amrani doit répondre'), findsOneWidget);
    await tap(tester, 'Annuler la demande');
    await tap(tester, 'Garder la demande');
    expect(api.calls, isNot(contains('cancel')));
    await tap(tester, 'Annuler la demande');
    await tap(tester, 'Annuler la demande');
    expect(find.text('Emprunt annulé'), findsOneWidget);
    expect(find.text('Annuler la demande'), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Aucune demande envoyée'), findsOneWidget);
    await tap(tester, 'Historique');
    expect(find.text('Emprunt annulé'), findsOneWidget);
    expect(find.text('Propriétaire : Youssef Amrani'), findsOneWidget);
  });

  testWidgets('from the book, a request leads back to the catalogue', (
    tester,
  ) async {
    await open(tester, AppRoutes.catalogueBook('other'));
    await tap(tester, "Demander l'emprunt");
    await tap(tester, 'Voir ma demande');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await openTab(tester, 'Accueil');
    expect(find.text('Trouver un livre').hitTestable(), findsOneWidget);
  });

  testWidgets('a request that fails can be sent again', (tester) async {
    api.beforeChange = () async => throw networkError;
    await open(tester, AppRoutes.catalogueBook('other'));
    await tap(tester, "Demander l'emprunt");
    expect(find.text(networkError.message), findsOneWidget);

    api.beforeChange = () async {};
    await tap(tester, "Demander l'emprunt");
    expect(find.text('Voir ma demande'), findsOneWidget);
  });

  testWidgets('the owner accepts with an address', (tester) async {
    api.borrowings = [receivedModel()];
    await open(tester);
    await openTab(tester, 'Activité');
    await tap(tester, 'Reçues');
    expect(find.text('À vous de répondre'), findsOneWidget);
    await tap(tester, 'Atomic Habits');
    expect(find.text('14 décembre 2026'), findsOneWidget);

    await tap(tester, 'Accepter');
    await tap(tester, 'Accepter la demande');
    expect(find.text("L'adresse de collecte est obligatoire."), findsOneWidget);
    await fill(tester, {'Adresse de collecte': '12, rue Ibn Batouta, Fès'});
    await tester.pump();
    expect(find.text("L'adresse de collecte est obligatoire."), findsNothing);
    await tap(tester, 'Accepter la demande');

    expect(api.calls, contains('accept 12, rue Ibn Batouta, Fès'));
    expect(find.text('Où prendre le livre ?'), findsNothing);
    expect(find.text('Livre réservé pour Karim Alaoui'), findsOneWidget);
    expect(find.text('15 décembre 2026'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('À vous de répondre'), findsNothing);
    expect(find.text('En cours'), findsOneWidget);
    // The book is reserved everywhere.
    await openTab(tester, 'Bibliothèque');
    expect(find.text('Réservé'), findsOneWidget);
    await openTab(tester, 'Accueil');
    expect(find.text('Atomic Habits'), findsNothing);
  });

  testWidgets('the panel keeps the address when the answer fails', (
    tester,
  ) async {
    api
      ..borrowings = [receivedModel()]
      ..beforeChange = () async => throw networkError;
    await open(tester, AppRoutes.borrowing('received'));
    await tap(tester, 'Accepter');
    await fill(tester, {'Adresse de collecte': '12, rue Ibn Batouta, Fès'});
    await tap(tester, 'Accepter la demande');
    expect(find.text(networkError.message), findsOneWidget);
    expect(find.text('12, rue Ibn Batouta, Fès'), findsOneWidget);
  });

  testWidgets('the panel stays above the keyboard', (tester) async {
    api.borrowings = [receivedModel()];
    await open(tester, AppRoutes.borrowing('received'));
    await tap(tester, 'Accepter');
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.text('Accepter la demande')).dy,
      lessThan(780 - 300),
    );
  });

  testWidgets('the owner refuses', (tester) async {
    api.borrowings = [receivedModel()];
    await open(tester, AppRoutes.borrowing('received'));
    await tap(tester, 'Refuser');
    await tap(tester, 'Refuser la demande');
    expect(api.calls, contains('reject'));
    expect(find.text('Demande refusée'), findsOneWidget);
    expect(find.text('Accepter'), findsNothing);
  });

  testWidgets('a refusal that fails says why', (tester) async {
    api
      ..borrowings = [receivedModel()]
      ..beforeChange = () async => throw networkError;
    await open(tester, AppRoutes.borrowing('received'));
    await tap(tester, 'Refuser');
    await tap(tester, 'Refuser la demande');
    expect(find.text(networkError.message), findsOneWidget);
    expect(find.text('Accepter'), findsOneWidget);
  });

  testWidgets('a second request for a reserved book can only be refused', (
    tester,
  ) async {
    api.borrowings = [receivedModel(bookStatus: 'RESERVED')];
    await open(tester, AppRoutes.borrowing('received'));
    expect(find.text('Livre déjà réservé'), findsOneWidget);
    expect(find.text('Accepter'), findsNothing);
    expect(find.text('Refuser'), findsOneWidget);
  });

  testWidgets('an accepted borrowing is cancelled until a delivery exists', (
    tester,
  ) async {
    api.borrowings = [receivedModel(status: 'ACCEPTED')];
    final container = await open(tester, AppRoutes.borrowing('received'));
    await tap(tester, "Annuler l'emprunt");
    await tap(tester, "Annuler l'emprunt");
    expect(api.calls, contains('cancel'));

    api.borrowings = [
      receivedModel(id: 'x', status: 'ACCEPTED', outboundDeliveryId: 'd'),
    ];
    container.read(appRouterProvider).go(AppRoutes.borrowing('x'));
    await tester.pumpAndSettle();
    expect(find.text('La livraison est organisée'), findsOneWidget);
    expect(find.text('Suivre la livraison'), findsOneWidget);
    expect(find.text("Annuler l'emprunt"), findsNothing);
  });

  testWidgets('the book says what its borrower can do', (tester) async {
    api
      ..books.setStatus('other', 'RESERVED')
      ..borrowings = [
        borrowingModel(id: 'b', bookId: 'other', bookStatus: 'RESERVED'),
      ];
    await open(tester, AppRoutes.catalogueBook('other'));
    expect(
      find.textContaining('Votre demande reste en attente'),
      findsOneWidget,
    );
    await tap(tester, 'Voir ma demande');
    expect(find.text('Livre réservé pour un autre membre'), findsOneWidget);

    // Its book opens above, and leads back.
    api.answer('b', 'ACCEPTED', bookStatus: 'RESERVED');
    await tap(tester, 'La Boîte à merveilles');
    expect(find.text('Ce livre est réservé pour vous.'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Propriétaire'), findsOneWidget);
  });

  testWidgets('the list shows the answer given while it was hidden', (
    tester,
  ) async {
    api.borrowings = [borrowingModel(id: 'b', bookId: 'other')];
    await open(tester, AppRoutes.activity);
    expect(find.text('En attente de réponse'), findsOneWidget);
    await openTab(tester, 'Profil');
    api.answer('b', 'ACCEPTED', bookStatus: 'RESERVED');
    await openTab(tester, 'Activité');
    expect(find.text('Demande acceptée'), findsOneWidget);
  });

  testWidgets('the list under a borrowing opened from a book is refreshed', (
    tester,
  ) async {
    await open(tester, AppRoutes.catalogueBook('other'));
    await tap(tester, "Demander l'emprunt");
    await tap(tester, 'Voir ma demande');
    api.answer('new-0', 'ACCEPTED', bookStatus: 'RESERVED');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Demande acceptée'), findsOneWidget);
  });

  testWidgets('a refused request leads to the other books', (tester) async {
    api.borrowings = [borrowingModel(id: 'b', status: 'REJECTED')];
    await open(tester, AppRoutes.borrowing('b'));
    await tap(tester, 'Trouver un autre livre');
    expect(find.text('Trouver un livre'), findsOneWidget);
  });

  testWidgets('an unknown borrowing leads back to the list', (tester) async {
    await open(tester, AppRoutes.borrowing('unknown'));
    expect(find.text('Emprunt introuvable'), findsOneWidget);
    await tap(tester, 'Voir mes emprunts');
    expect(find.text('Mes emprunts'), findsOneWidget);
  });

  testWidgets('a heading is not read as a part of the first row', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    api.borrowings = [receivedModel()];
    await open(tester, AppRoutes.activity);
    await tap(tester, 'Reçues');
    expect(
      tester.getSemantics(find.text('À vous de répondre')),
      matchesSemantics(label: 'À vous de répondre', isHeader: true),
    );
    expect(
      tester.getSemantics(find.text('Atomic Habits')).label,
      'Atomic Habits\nEmprunteur : Karim Alaoui\nEn attente de réponse',
    );
    semantics.dispose();
  });

  testWidgets('accessibility: the screens of a borrowing', (tester) async {
    final semantics = tester.ensureSemantics();
    api.borrowings = [receivedModel(), borrowingModel(id: 'b')];
    final container = await open(tester);
    for (final route in [
      AppRoutes.activity,
      AppRoutes.borrowing('received'),
      AppRoutes.borrowing('b'),
      AppRoutes.borrowedBook('b', 'other'),
    ]) {
      container.read(appRouterProvider).go(route);
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    }
    semantics.dispose();
  });

  test('dates are written in French', () {
    expect(formatDate(DateTime(2026, 12, 14)), '14 décembre 2026');
    expect(formatDate(DateTime(2027, 8)), '1er août 2027');
    expect(formatDayAndTime(DateTime(2026, 12, 17, 9, 5)), '17 décembre, 9:05');
  });
}
