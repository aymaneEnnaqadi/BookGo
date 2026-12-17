import 'dart:async';

import 'package:bookgo/domain/models/app_exception.dart';
import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_books.dart';
import '../support/fake_deliveries.dart';
import '../support/fake_drivers.dart';
import '../support/fakes.dart';
import '../support/pump_app.dart';

const _nbsp = '\u00A0';

void main() {
  late FakeDeliveryApi api;

  void startAt(String status) => api
    ..deliveries = [transportedAt(status)]
    ..transported = [missionModel(status: status)];

  setUp(() {
    api = FakeDeliveryApi(drivers: FakeDriverApi(availableDriver));
    startAt('ASSIGNED');
  });

  Future<ProviderContainer> open(WidgetTester tester, [String? route]) async {
    final container = await pumpApp(
      tester,
      deliveries: api,
      storage: FakeTokenStorage(token: salmaDriverToken, email: salma.email),
    );
    container.read(appRouterProvider).go(route ?? AppRoutes.mission('mission'));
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

  Future<void> collect(WidgetTester tester, String code) async {
    await fill(tester, {'Code de collecte': code});
    await tap(tester, 'Valider la collecte');
  }

  testWidgets('TEST-07: transports a book from the pickup to the payment', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Étape 1 sur 4'), findsOneWidget);
    expect(find.text('12, rue Ibn Batouta, Fès'), findsOneWidget);
    await collect(tester, '482915');
    expect(api.calls, contains('verify PICKUP 482915'));

    expect(find.text('Livre récupéré'), findsOneWidget);
    expect(find.text('14, avenue Al Massira, Agdal, Rabat'), findsOneWidget);
    await tap(tester, 'Démarrer le transport');

    expect(find.text('Remettez le livre'), findsOneWidget);
    // The first code is not left in the field.
    expect(find.text('482${_nbsp}915'), findsNothing);
    await fill(tester, {'Code de livraison': '730264'});
    await tap(tester, 'Valider la remise');
    expect(api.calls, contains('verify DELIVERY 730264'));

    expect(find.text('Encaissez 15,00${_nbsp}MAD'), findsOneWidget);
    // The book is delivered: there is nothing left to fail.
    expect(find.text('Déclarer un échec'), findsNothing);
    await tap(tester, 'Enregistrer le paiement');
    expect(find.text('15,00${_nbsp}MAD encaissés'), findsOneWidget);
    expect(find.text('Remise, 17 décembre, 16:20'), findsOneWidget);

    await tap(tester, 'Voir les missions');
    expect(find.text('À faire maintenant'), findsNothing);
    await openTab(tester, 'Historique');
    await tap(tester, 'Mission terminée');
    expect(find.text('15,00${_nbsp}MAD encaissés'), findsOneWidget);
  });

  testWidgets('a code needs six digits', (tester) async {
    await open(tester);
    await collect(tester, '4829');
    expect(find.text('Le code doit avoir six chiffres.'), findsOneWidget);
    expect(api.calls.where((call) => call.startsWith('verify')), isEmpty);
    await fill(tester, {'Code de collecte': '48291'});
    await tester.pump();
    expect(find.text('Le code doit avoir six chiffres.'), findsNothing);
  });

  testWidgets('TEST-08: a wrong code stays at the same step, then is blocked', (
    tester,
  ) async {
    await open(tester);
    await collect(tester, '000000');
    expect(
      find.text('Code incorrect. Il vous reste 4 essais.'),
      findsOneWidget,
    );
    expect(find.text('Récupérez le livre'), findsOneWidget);
    for (var i = 1; i < 5; i++) {
      await collect(tester, '00000$i');
    }
    expect(find.text('Code bloqué'), findsOneWidget);
    expect(find.textContaining('Laissez le livre à Youssef'), findsOneWidget);
    expect(find.text('Valider la collecte'), findsNothing);
    expect(find.byType(TextField), findsNothing);

    await tap(tester, 'Déclarer un échec');
    await fill(tester, {'Motif': 'Code bloqué.'});
    await tap(tester, "Déclarer l'échec");
    expect(find.text('Mission arrêtée'), findsOneWidget);
    expect(find.text('Code bloqué.'), findsOneWidget);
  });

  testWidgets('the code stays in the field when the network fails', (
    tester,
  ) async {
    api.beforeAnswer = () async => throw networkError;
    await open(tester);
    await collect(tester, '482915');
    expect(
      find.text('Connexion impossible. Gardez le code et réessayez.'),
      findsOneWidget,
    );
    expect(find.text('482${_nbsp}915'), findsOneWidget);
    api.beforeAnswer = () async {};
    await tap(tester, 'Valider la collecte');
    expect(find.text('Livre récupéré'), findsOneWidget);
  });

  testWidgets('a step whose answer was lost shows the next one', (
    tester,
  ) async {
    await open(tester);
    api
      ..advance('mission', 'PICKED_UP')
      ..beforeAnswer = () async => throw const AppException(
        code: 'CODE_ALREADY_USED',
        message: 'Ce code a déjà servi.',
      );
    await collect(tester, '482915');
    expect(find.text('Livre récupéré'), findsOneWidget);
    expect(find.text('Ce code a déjà servi.'), findsNothing);
  });

  testWidgets('a refusal at the same step is shown', (tester) async {
    startAt('PICKED_UP');
    await open(tester);
    api.beforeAnswer = () async => throw invalidDeliveryState;
    await tap(tester, 'Démarrer le transport');
    expect(find.text(invalidDeliveryState.message), findsOneWidget);
    expect(find.text('Livre récupéré'), findsOneWidget);
  });

  testWidgets('a payment without answer can be sent again', (tester) async {
    startAt('DELIVERED');
    api.beforeAnswer = () async => throw networkError;
    await open(tester);
    await tap(tester, 'Enregistrer le paiement');
    expect(
      find.textContaining('un seul paiement sera enregistré'),
      findsOneWidget,
    );
    api.beforeAnswer = () async {};
    await tap(tester, 'Enregistrer le paiement');
    expect(find.text('Mission terminée'), findsOneWidget);
  });

  testWidgets('nothing else can be done while a step is sent', (tester) async {
    startAt('PICKED_UP');
    final answer = Completer<void>();
    api.beforeAnswer = () => answer.future;
    await open(tester);
    await tester.tap(find.text('Démarrer le transport'));
    await tester.pump();
    expect(find.text('Envoi en cours'), findsOneWidget);
    await tester.tap(find.text('Déclarer un échec'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Déclarer un échec ?'), findsNothing);
    answer.complete();
    await tester.pumpAndSettle();
    expect(find.text('Remettez le livre'), findsOneWidget);
  });

  testWidgets('declares a failure, with a reason', (tester) async {
    startAt('IN_TRANSIT');
    await open(tester);
    await tap(tester, 'Déclarer un échec');
    await tap(tester, 'Continuer la mission');
    expect(find.text('Remettez le livre'), findsOneWidget);

    await tap(tester, 'Déclarer un échec');
    await tap(tester, "Déclarer l'échec");
    expect(find.text('Le motif est obligatoire.'), findsOneWidget);
    await fill(tester, {'Motif': " Personne à l'adresse. "});
    api.beforeAnswer = () async => throw networkError;
    await tap(tester, "Déclarer l'échec");
    expect(find.text(networkError.message), findsOneWidget);

    api.beforeAnswer = () async {};
    await tap(tester, "Déclarer l'échec");
    expect(api.calls, contains("fail Personne à l'adresse."));
    expect(find.text('Mission arrêtée'), findsOneWidget);
    expect(find.text("Personne à l'adresse."), findsOneWidget);
    expect(find.text('Collecte, 17 décembre, 14:05'), findsOneWidget);
    expect(find.text('Remise non effectuée'), findsOneWidget);

    await tap(tester, 'Voir les missions');
    await openTab(tester, 'Historique');
    expect(find.text('Échec de livraison'), findsOneWidget);
  });

  testWidgets('with large text, a wrong code shows its error', (tester) async {
    await open(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();
    await collect(tester, '000000');
    expect(
      tester.getBottomLeft(find.textContaining('Code incorrect.')).dy,
      lessThan(tester.getTopLeft(find.text('Valider la collecte')).dy),
    );
  });

  testWidgets('the button stays above the keyboard', (tester) async {
    await open(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.text('Valider la collecte')).dy,
      lessThan(780 - 300),
    );
  });

  testWidgets('the history loads more and can be retried', (tester) async {
    api
      ..transported = [
        for (var i = 0; i < 25; i++)
          missionModel(id: '$i', status: 'COMPLETED', pickup: 'Ville $i'),
      ]
      ..beforeSearch = () async => throw networkError;
    await open(tester, AppRoutes.missionHistory);
    api.beforeSearch = () async {};
    await tap(tester, 'Réessayer');
    expect(find.text('Ville 0'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ville 24'),
      400,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Ville 24'), findsOneWidget);
  });

  testWidgets('accessibility: the steps and the history', (tester) async {
    final semantics = tester.ensureSemantics();
    final container = await open(tester);
    Future<void> check(String name) async {
      for (final guideline in [
        textContrastGuideline,
        labeledTapTargetGuideline,
        androidTapTargetGuideline,
      ]) {
        await expectLater(tester, meetsGuideline(guideline), reason: name);
      }
    }

    for (final status in [
      // First, so that the history has a row.
      'COMPLETED',
      'ASSIGNED',
      'PICKED_UP',
      'IN_TRANSIT',
      'DELIVERED',
      'FAILED',
    ]) {
      startAt(status);
      container.read(appRouterProvider).go(AppRoutes.missionHistory);
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go(AppRoutes.mission('mission'));
      await tester.pumpAndSettle();
      await check(status);
    }
    container.read(appRouterProvider).go(AppRoutes.missionHistory);
    await tester.pumpAndSettle();
    await check('history');
    expect(
      tester.getSemantics(find.text('Mission terminée')).label,
      'Fès\nvers\nRabat\nLivraison, 15,00${_nbsp}MAD\nMission terminée',
    );
    semantics.dispose();
  });
}
