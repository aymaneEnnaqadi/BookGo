import 'package:bookgo/data/models/auth_model.dart';
import 'package:bookgo/data/repositories/session_repository.dart';
import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_books.dart';
import '../support/fake_drivers.dart';
import '../support/fakes.dart';
import '../support/pump_app.dart';

void main() {
  late FakeAccountApi accounts;
  late FakeDriverApi drivers;

  setUp(() {
    accounts = FakeAccountApi();
    drivers = FakeDriverApi();
  });

  Future<void> go(
    WidgetTester tester,
    ProviderContainer container,
    String route,
  ) async {
    container.read(appRouterProvider).go(route);
    await tester.pumpAndSettle();
  }

  Future<ProviderContainer> open(
    WidgetTester tester, {
    String? token,
    String route = AppRoutes.profile,
  }) async {
    final container = await pumpApp(
      tester,
      api: accounts,
      drivers: drivers,
      storage: FakeTokenStorage(token: token ?? salmaToken, email: salma.email),
    );
    await go(tester, container, route);
    return container;
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('applies from the profile', (tester) async {
    await open(tester);
    await tap(tester, 'Devenir livreur');
    expect(find.text('Salma Bennani'), findsOneWidget);

    await tap(tester, 'Envoyer ma candidature');
    expect(find.text('Choisissez votre moyen de transport.'), findsOneWidget);

    await tap(tester, 'Voiture');
    expect(find.text('Choisissez votre moyen de transport.'), findsNothing);
    await tap(tester, 'Envoyer ma candidature');

    expect(find.text('En attente de validation'), findsOneWidget);
    expect(find.text('Voiture'), findsOneWidget);
    expect(find.text('Envoyer ma candidature'), findsNothing);
    expect(drivers.calls, ['getOwnProfile', 'apply CAR']);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Devenir livreur'), findsOneWidget);
  });

  testWidgets('keeps the choice when the request fails', (tester) async {
    drivers.beforeApply = () async => throw networkError;
    await open(tester, route: AppRoutes.driverApplication);
    await tap(tester, 'Moto ou scooter');
    await tap(tester, 'Envoyer ma candidature');
    expect(find.text(networkError.message), findsOneWidget);

    drivers.beforeApply = () async {};
    await tap(tester, 'Envoyer ma candidature');
    expect(find.text('En attente de validation'), findsOneWidget);
    expect(drivers.calls.last, 'apply MOTORCYCLE');
  });

  testWidgets('sees the answer by pulling the screen down', (tester) async {
    drivers.driver = pendingDriver;
    await open(tester, route: AppRoutes.driverApplication);
    expect(find.text('En attente de validation'), findsOneWidget);

    drivers.driver = rejectedDriver;
    await tester.fling(
      find.text('En attente de validation'),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('Candidature refusée'), findsOneWidget);
    expect(find.text(rejectedDriver.rejectionReason!), findsOneWidget);
  });

  testWidgets('applies again after a refusal', (tester) async {
    drivers.driver = rejectedDriver;
    await open(tester, route: AppRoutes.driverApplication);

    // Back to the reason without sending anything.
    await tap(tester, 'Refaire ma candidature');
    expect(find.text('Devenir livreur'), findsOneWidget);
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();
    expect(find.text('Motif du refus'), findsOneWidget);

    await tap(tester, 'Refaire ma candidature');
    await tap(tester, 'Voiture');
    await tap(tester, 'Envoyer ma candidature');
    expect(find.text('En attente de validation'), findsOneWidget);
    expect(find.text('Motif du refus'), findsNothing);
  });

  testWidgets('an error can be retried', (tester) async {
    drivers.beforeGet = () async => throw networkError;
    await open(tester, route: AppRoutes.driverApplication);
    expect(find.text('Connexion impossible'), findsOneWidget);

    drivers.beforeGet = () async {};
    await tap(tester, 'Réessayer');
    expect(find.text('Envoyer ma candidature'), findsOneWidget);
  });

  testWidgets('the driver space opens after a new login', (tester) async {
    drivers.driver = approvedDriver;
    accounts.onLogin = () async =>
        AuthModel(accessToken: salmaDriverToken, user: salma);
    await open(tester, route: AppRoutes.driverApplication);
    await tap(tester, 'Se reconnecter');

    // The email is kept, and nothing says that the session expired.
    expect(find.text(salma.email), findsOneWidget);
    expect(find.textContaining('Votre session a expiré.'), findsNothing);
    await fill(tester, {'Mot de passe': 'motdepasse'});
    await tap(tester, 'Se connecter');
    expect(find.text('Trouver un livre'), findsOneWidget);

    await openTab(tester, 'Profil');
    expect(find.text('Devenir livreur'), findsNothing);
    await tap(tester, "Passer à l'espace livreur");
    expect(find.text('Vous êtes indisponible'), findsOneWidget);
    expect(find.text('Bibliothèque'), findsNothing);

    await openTab(tester, 'Historique');
    expect(find.text('Aucune mission terminée'), findsOneWidget);

    await openTab(tester, 'Profil');
    await tap(tester, "Passer à l'espace membre");
    expect(find.text('Trouver un livre'), findsOneWidget);
  });

  testWidgets('edits the profile without leaving the driver space', (
    tester,
  ) async {
    await open(
      tester,
      token: salmaDriverToken,
      route: AppRoutes.driverSpaceProfile,
    );
    await tap(tester, 'Modifier le profil');
    await fill(tester, {'Nom complet': 'Salma B.'});
    await tap(tester, 'Enregistrer');

    expect(find.text('Salma B.'), findsOneWidget);
    expect(find.text("Passer à l'espace membre"), findsOneWidget);
  });

  testWidgets('a member cannot open the driver space', (tester) async {
    final container = await open(tester);
    for (final route in [
      AppRoutes.missions,
      AppRoutes.missionHistory,
      AppRoutes.driverSpaceProfile,
      AppRoutes.editDriverSpaceProfile,
    ]) {
      await go(tester, container, AppRoutes.activity);
      await go(tester, container, route);
      expect(find.text('Trouver un livre'), findsOneWidget, reason: route);
    }
  });

  testWidgets('a driver has nothing to apply for', (tester) async {
    final container = await open(tester, token: salmaDriverToken);
    for (final route in [AppRoutes.driverApplication, AppRoutes.applyAgain]) {
      await go(tester, container, AppRoutes.home);
      await go(tester, container, route);
      expect(find.text("Passer à l'espace livreur"), findsOneWidget);
    }
    expect(drivers.calls, isEmpty);
  });

  testWidgets('screens follow the accessibility guidelines', (tester) async {
    final semantics = tester.ensureSemantics();
    Future<void> check() async {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }

    final container = await open(tester, route: AppRoutes.driverApplication);
    await tap(tester, 'Voiture');
    await check();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Voiture')),
      isSemantics(
        label: 'Voiture',
        isChecked: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );
    for (final driver in [pendingDriver, rejectedDriver, approvedDriver]) {
      drivers.driver = driver;
      await go(tester, container, AppRoutes.profile);
      await go(tester, container, AppRoutes.driverApplication);
      expect(find.text('Ma candidature livreur'), findsOneWidget);
      await check();
    }
    await container
        .read(sessionRepositoryProvider.notifier)
        .start(token: salmaDriverToken, email: salma.email);
    for (final route in [
      AppRoutes.missions,
      AppRoutes.missionHistory,
      AppRoutes.driverSpaceProfile,
    ]) {
      await go(tester, container, route);
      await check();
    }
    semantics.dispose();
  });
}
