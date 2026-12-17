import 'dart:async';

import 'package:bookgo/domain/models/app_exception.dart';
import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_books.dart';
import '../support/fake_borrowings.dart';
import '../support/fake_deliveries.dart';
import '../support/fakes.dart';
import '../support/pump_app.dart';

const _address = {'Votre adresse': '14, avenue Al Massira, Agdal, Rabat'};
const _nbsp = ' ';

void main() {
  late FakeDeliveryApi api;

  setUp(() {
    api = FakeDeliveryApi(
      borrowings: FakeBorrowingApi(FakeBookApi(const []), [
        borrowingModel(id: 'b', bookStatus: 'RESERVED', status: 'ACCEPTED'),
        receivedModel(id: 'lent', bookStatus: 'RESERVED', status: 'ACCEPTED'),
      ]),
    );
  });

  Future<ProviderContainer> open(WidgetTester tester, String route) async {
    final container = await pumpApp(
      tester,
      deliveries: api,
      storage: FakeTokenStorage(token: salmaToken, email: salma.email),
    );
    container.read(appRouterProvider).go(route);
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

  Future<void> add(WidgetTester tester, int dirhams) async {
    for (var i = 0; i < dirhams; i++) {
      await tester.tap(find.byTooltip('Ajouter 1 MAD'));
      await tester.pump();
    }
  }

  testWidgets('organizes a delivery, then follows it', (tester) async {
    await open(tester, AppRoutes.borrowing('b'));
    await tap(tester, 'Organiser la livraison');
    expect(find.text('Chez Youssef Amrani'), findsOneWidget);

    await add(tester, 5);
    await tester.tap(find.byTooltip('Enlever 1 MAD'));
    await tester.pump();
    expect(find.text('14,00${_nbsp}MAD'), findsOneWidget);
    await tap(tester, 'Confirmer pour 14,00${_nbsp}MAD');
    expect(find.text('Indiquez votre adresse, avec la ville.'), findsOneWidget);
    expect(api.keys, isEmpty);

    await fill(tester, _address);
    await tester.pump();
    expect(find.text('Indiquez votre adresse, avec la ville.'), findsNothing);
    await tap(tester, 'Confirmer pour 14,00${_nbsp}MAD');
    expect(
      api.calls,
      contains('create OUTBOUND 14.00 14, avenue Al Massira, Agdal, Rabat'),
    );
    expect(find.text('Un livreur doit accepter'), findsOneWidget);
    expect(find.text('12, rue Ibn Batouta, Fès'), findsOneWidget);

    // Not back to the request, and the old button is gone.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('La livraison est organisée'), findsOneWidget);
    expect(find.text('Organiser la livraison'), findsNothing);
    expect(find.text("Annuler l'emprunt"), findsNothing);

    await tap(tester, 'Suivre la livraison');
    expect(find.text('Un livreur doit accepter'), findsOneWidget);
  });

  testWidgets('the supplement cannot go below zero', (tester) async {
    await open(tester, AppRoutes.organizeDelivery('b'));
    final lower = find.ancestor(
      of: find.byIcon(Icons.remove_rounded),
      matching: find.byType(IconButton),
    );
    expect(tester.widget<IconButton>(lower).onPressed, isNull);
    await add(tester, 1);
    expect(tester.widget<IconButton>(lower).onPressed, isNotNull);
  });

  testWidgets('trying again sends the same key', (tester) async {
    api.beforeCreate = () async => throw networkError;
    await open(tester, AppRoutes.organizeDelivery('b'));
    await fill(tester, _address);
    await tap(tester, 'Confirmer pour 10,00${_nbsp}MAD');
    expect(find.textContaining('Réessayez sans risque'), findsOneWidget);

    api.beforeCreate = () async {};
    await tap(tester, 'Réessayer');
    expect(find.text('Un livreur doit accepter'), findsOneWidget);
    expect(api.keys, hasLength(2));
    expect(api.keys.toSet(), hasLength(1));
  });

  testWidgets('nothing can be changed while the request is sent', (
    tester,
  ) async {
    final answer = Completer<void>();
    api.beforeCreate = () => answer.future;
    await open(tester, AppRoutes.organizeDelivery('b'));
    await fill(tester, _address);
    await tester.tap(find.text('Confirmer pour 10,00${_nbsp}MAD'));
    await tester.pump();
    expect(find.text('Envoi en cours'), findsOneWidget);
    for (final button in tester.widgetList<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.add_rounded),
        matching: find.byType(IconButton),
      ),
    )) {
      expect(button.onPressed, isNull);
    }
    answer.complete();
    await tester.pumpAndSettle();
    expect(api.keys, hasLength(1));
  });

  testWidgets('TEST-04: a price below the new minimum is refused', (
    tester,
  ) async {
    api.beforeCreate = () async => api.minimumPrice = '16.00';
    await open(tester, AppRoutes.organizeDelivery('b'));
    await fill(tester, _address);
    await add(tester, 5);
    await tap(tester, 'Confirmer pour 15,00${_nbsp}MAD');
    expect(
      find.textContaining('vient de passer à 16,00${_nbsp}MAD'),
      findsOneWidget,
    );
    expect(api.deliveries, isEmpty);

    await tap(tester, 'Confirmer pour 16,00${_nbsp}MAD');
    expect(api.deliveries.single.proposedPrice, '16.00');
    expect(api.keys.toSet(), hasLength(1));
  });

  testWidgets('a higher minimum keeps a total that is high enough', (
    tester,
  ) async {
    api.beforeCreate = () async {
      if (api.minimumPrice == '10.00') {
        api.minimumPrice = '12.00';
        throw priceBelowMinimum;
      }
    };
    await open(tester, AppRoutes.organizeDelivery('b'));
    await fill(tester, _address);
    await add(tester, 5);
    await tap(tester, 'Confirmer pour 15,00${_nbsp}MAD');
    expect(find.text('3,00${_nbsp}MAD'), findsOneWidget);
    expect(find.text('Confirmer pour 15,00${_nbsp}MAD'), findsOneWidget);
  });

  testWidgets('a borrowing that changed leads back to it', (tester) async {
    api.beforeCreate = () async => throw alreadyOrganized;
    await open(tester, AppRoutes.organizeDelivery('b'));
    await fill(tester, _address);
    await tap(tester, 'Confirmer pour 10,00${_nbsp}MAD');
    expect(find.text('Cet emprunt a changé'), findsOneWidget);
    await tap(tester, "Voir l'emprunt");
    expect(find.text('Demande acceptée'), findsWidgets);
    expect(find.text('Cet emprunt a changé'), findsNothing);
  });

  testWidgets('a request cut in the middle is confirmed with its id', (
    tester,
  ) async {
    api.borrowings!.link('b', 'reserved');
    await open(tester, AppRoutes.borrowing('b'));
    await tap(tester, 'Suivre la livraison');
    expect(find.text('Livraison à confirmer'), findsOneWidget);

    await tap(tester, 'Organiser la livraison');
    await fill(tester, _address);
    await tap(tester, 'Confirmer pour 10,00${_nbsp}MAD');
    expect(api.keys, ['reserved']);
    expect(find.text('Un livreur doit accepter'), findsOneWidget);
  });

  testWidgets('the owner waits when the request was cut', (tester) async {
    api.borrowings!.link('lent', 'reserved');
    await open(tester, AppRoutes.delivery('lent', 'reserved'));
    expect(find.text('Livraison pas encore confirmée'), findsOneWidget);
    expect(find.text('Organiser la livraison'), findsNothing);

    api.deliveries = [sentDeliveryAt('PENDING', id: 'reserved')];
    await tap(tester, 'Actualiser');
    expect(find.text('Un livreur doit accepter'), findsOneWidget);
  });

  testWidgets('each member reads only their own code', (tester) async {
    api.deliveries = [
      deliveryAt('ASSIGNED', id: 'received'),
      sentDeliveryAt('ASSIGNED', id: 'sent'),
    ];
    final container = await open(tester, AppRoutes.delivery('b', 'received'));
    expect(find.text('730${_nbsp}264'), findsOneWidget);
    expect(find.text('Nadia Tazi'), findsOneWidget);
    expect(api.calls.where((call) => call.startsWith('getCode')), [
      'getCode DELIVERY',
    ]);

    api.calls.clear();
    container.read(appRouterProvider).go(AppRoutes.delivery('lent', 'sent'));
    await tester.pumpAndSettle();
    expect(find.text('482${_nbsp}915'), findsOneWidget);
    expect(api.calls.where((call) => call.startsWith('getCode')), [
      'getCode PICKUP',
    ]);
  });

  testWidgets('a code that cannot be loaded is asked again', (tester) async {
    api
      ..deliveries = [deliveryAt('ASSIGNED')]
      ..beforeCode = () async => throw networkError;
    await open(tester, AppRoutes.delivery('b', 'delivery'));
    expect(find.text('Progression'), findsOneWidget);
    expect(
      find.textContaining("Le code n'a pas pu être chargé."),
      findsOneWidget,
    );
    api.beforeCode = () async {};
    await tap(tester, 'Réessayer');
    expect(find.text('730${_nbsp}264'), findsOneWidget);
  });

  testWidgets('a blocked code cannot be asked again', (tester) async {
    api
      ..deliveries = [deliveryAt('IN_TRANSIT')]
      ..beforeCode = () async => throw blockedCode;
    await open(tester, AppRoutes.delivery('b', 'delivery'));
    expect(find.textContaining('Ce code est bloqué'), findsOneWidget);
    expect(find.text('Réessayer'), findsNothing);
  });

  testWidgets('both members read why a delivery failed', (tester) async {
    api.deliveries = [
      deliveryAt('FAILED', id: 'received'),
      sentDeliveryAt('FAILED', id: 'sent'),
    ];
    final container = await open(tester, AppRoutes.delivery('b', 'received'));
    expect(find.textContaining("Personne à l'adresse"), findsOneWidget);
    container.read(appRouterProvider).go(AppRoutes.delivery('lent', 'sent'));
    await tester.pumpAndSettle();
    expect(find.textContaining("Personne à l'adresse"), findsOneWidget);
  });

  testWidgets('M06 is right when the user comes back after the handover', (
    tester,
  ) async {
    api
      ..deliveries = [deliveryAt('IN_TRANSIT')]
      ..borrowings!.link('b', 'delivery');
    await open(tester, AppRoutes.borrowing('b'));
    await tap(tester, 'Suivre la livraison');

    api.borrowings!.borrowings = [
      borrowingModel(
        id: 'b',
        bookStatus: 'BORROWED',
        status: 'BORROWED',
        acceptedAt: '2026-12-15T12:00:00Z',
        borrowedAt: '2026-12-18T12:00:00Z',
        outboundDeliveryId: 'delivery',
      ),
    ];
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Le livre est chez vous'), findsOneWidget);
    await tap(tester, 'Voir la livraison');
    expect(find.text('Progression'), findsOneWidget);
  });

  testWidgets('a code already used shows the new step', (tester) async {
    api.deliveries = [sentDeliveryAt('ASSIGNED')];
    api.beforeCode = () async {
      api.deliveries = [sentDeliveryAt('PICKED_UP')];
      throw const AppException(
        code: 'CODE_ALREADY_USED',
        message: 'Ce code a déjà servi.',
      );
    };
    await open(tester, AppRoutes.delivery('lent', 'delivery'));
    expect(find.text('Vous avez remis le livre'), findsOneWidget);
    expect(api.calls.where((call) => call.startsWith('getCode')), hasLength(1));
  });

  testWidgets('pulling the screen down shows the new driver and the code', (
    tester,
  ) async {
    api.deliveries = [deliveryAt('PENDING')];
    await open(tester, AppRoutes.delivery('b', 'delivery'));
    expect(find.text("En attente d'un livreur"), findsNWidgets(2));

    api.deliveries = [deliveryAt('ASSIGNED')];
    await tester.fling(
      find.text('Un livreur doit accepter'),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('730${_nbsp}264'), findsOneWidget);
  });

  testWidgets('an unknown delivery leads back to the borrowings', (
    tester,
  ) async {
    await open(tester, AppRoutes.delivery('b', 'unknown'));
    expect(find.text('Livraison introuvable'), findsOneWidget);
    await tap(tester, 'Voir mes emprunts');
    expect(find.text('Mes emprunts'), findsOneWidget);
  });

  testWidgets('a request that cannot be prepared is loaded again', (
    tester,
  ) async {
    api.beforePrice = () async => throw networkError;
    await open(tester, AppRoutes.organizeDelivery('b'));
    expect(find.text('Connexion impossible'), findsOneWidget);
    api.beforePrice = () async {};
    await tap(tester, 'Réessayer');
    expect(find.text('Votre adresse'), findsOneWidget);
  });

  testWidgets('a code is read digit by digit, a step with its state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    api.deliveries = [deliveryAt('ASSIGNED')];
    await open(tester, AppRoutes.delivery('b', 'delivery'));
    expect(find.bySemanticsLabel('7 3 0 2 6 4'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Progression')),
      matchesSemantics(label: 'Progression', isHeader: true),
    );
    expect(
      tester.getSemantics(find.text('Livraison demandée')),
      isSemantics(
        label: 'Livraison demandée\n17 décembre, 10:12',
        value: 'Terminé',
      ),
    );
    semantics.dispose();
  });

  testWidgets('accessibility: the screens of a delivery', (tester) async {
    final semantics = tester.ensureSemantics();
    api.deliveries = [deliveryAt('ASSIGNED')];
    final container = await open(tester, AppRoutes.borrowing('b'));
    for (final route in [
      AppRoutes.borrowing('b'),
      AppRoutes.organizeDelivery('b'),
      AppRoutes.delivery('b', 'delivery'),
    ]) {
      container.read(appRouterProvider).go(route);
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    }
    semantics.dispose();
  });
}
