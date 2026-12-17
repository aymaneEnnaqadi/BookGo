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

const _nbsp = ' ';

void main() {
  late FakeDeliveryApi api;

  setUp(() {
    api = FakeDeliveryApi(
      drivers: FakeDriverApi(availableDriver),
      available: [
        missionModel(),
        missionModel(id: 'second', proposedPrice: '22.00', pickup: null),
      ],
    );
  });

  Future<ProviderContainer> open(
    WidgetTester tester, [
    String route = AppRoutes.missions,
  ]) async {
    final container = await pumpApp(
      tester,
      deliveries: api,
      storage: FakeTokenStorage(token: salmaDriverToken, email: salma.email),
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

  testWidgets('becomes available, then unavailable', (tester) async {
    api.drivers!.driver = approvedDriver;
    await open(tester);
    expect(find.text('Vous êtes indisponible'), findsOneWidget);
    // The server would refuse it.
    expect(api.calls, isNot(contains('getAvailable 0')));

    await tap(tester, 'Disponible');
    expect(api.drivers!.calls.last, 'setAvailable true');
    expect(find.text('Missions proposées'), findsOneWidget);
    expect(find.text('15,00${_nbsp}MAD'), findsOneWidget);
    expect(find.text('Vers Rabat'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(api.drivers!.calls.last, 'setAvailable false');
    expect(find.text('Missions proposées'), findsNothing);
    expect(find.text('Vous êtes indisponible'), findsOneWidget);
  });

  testWidgets('a switch that fails goes back', (tester) async {
    api.drivers!.driver = approvedDriver;
    api.drivers!.beforeSetAvailable = () async => throw networkError;
    await open(tester);
    await tap(tester, 'Disponible');
    expect(
      find.textContaining("Votre disponibilité n'a pas changé."),
      findsOneWidget,
    );
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  testWidgets('accepts a mission', (tester) async {
    await open(tester);
    await tap(tester, '15,00${_nbsp}MAD');
    expect(find.text('Adresses masquées'), findsOneWidget);
    expect(find.text('Youssef Amrani'), findsNothing);

    await tap(tester, 'Accepter la mission');
    expect(find.text('Récupérez le livre'), findsOneWidget);
    expect(find.text('12, rue Ibn Batouta, Fès'), findsOneWidget);
    expect(find.text('Accepter la mission'), findsNothing);

    // Its place in the list is already right, without waiting.
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump();
    expect(find.text('À faire maintenant'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Livreur affecté'), findsOneWidget);
    expect(find.text('15,00${_nbsp}MAD'), findsOneWidget);
    expect(find.text('22,00${_nbsp}MAD'), findsOneWidget);

    await tap(tester, 'Livreur affecté');
    expect(find.text('Récupérez le livre'), findsOneWidget);
  });

  testWidgets('refuses a mission, which stays for the others', (tester) async {
    await open(tester);
    await tap(tester, '15,00${_nbsp}MAD');
    await tap(tester, 'Refuser');
    expect(api.calls, contains('refuse'));
    expect(find.text('Missions'), findsWidgets);
    expect(find.text('15,00${_nbsp}MAD'), findsNothing);
    expect(find.text('22,00${_nbsp}MAD'), findsOneWidget);
    expect(api.available, hasLength(2));

    await tap(tester, '22,00${_nbsp}MAD');
    await tap(tester, 'Refuser');
    expect(find.text('Aucune mission pour le moment'), findsOneWidget);
  });

  testWidgets('a refusal that fails says why', (tester) async {
    api.beforeAnswer = () async => throw networkError;
    await open(tester, AppRoutes.mission('mission'));
    await tap(tester, 'Refuser');
    expect(find.text(networkError.message), findsOneWidget);
    expect(find.text('Accepter la mission'), findsOneWidget);
  });

  testWidgets('TEST-06: a mission taken by another driver leaves the list', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, '15,00${_nbsp}MAD');
    api.take('mission');
    await tap(tester, 'Accepter la mission');
    expect(find.text('Mission déjà prise'), findsOneWidget);
    await tap(tester, 'Voir les missions');
    expect(find.text('15,00${_nbsp}MAD'), findsNothing);
    expect(find.text('22,00${_nbsp}MAD'), findsOneWidget);
    expect(find.text('À faire maintenant'), findsNothing);
  });

  testWidgets('a cancelled mission leaves the list', (tester) async {
    await open(tester, AppRoutes.mission('mission'));
    api.beforeAnswer = () async {
      api.take('mission');
      throw const AppException(
        code: 'INVALID_DELIVERY_STATE',
        message: 'Cette mission a été annulée.',
      );
    };
    await tap(tester, 'Accepter la mission');
    expect(find.text('Mission indisponible'), findsOneWidget);
    await tap(tester, 'Voir les missions');
    expect(find.text('15,00${_nbsp}MAD'), findsNothing);
  });

  testWidgets('an acceptance without answer can be sent again', (tester) async {
    api.beforeAnswer = () async => throw networkError;
    await open(tester, AppRoutes.mission('mission'));
    await tap(tester, 'Accepter la mission');
    expect(find.textContaining('Connexion impossible.'), findsOneWidget);
    api.beforeAnswer = () async {};
    await tap(tester, 'Accepter la mission');
    expect(find.text('Récupérez le livre'), findsOneWidget);
  });

  testWidgets('an unavailable driver goes back to the switch', (tester) async {
    await open(tester, AppRoutes.mission('mission'));
    api.drivers!.driver = approvedDriver;
    await tap(tester, 'Accepter la mission');
    expect(find.textContaining('Vous êtes indisponible.'), findsOneWidget);
    expect(find.text('Accepter la mission'), findsNothing);
    await tap(tester, 'Voir les missions');
    expect(find.text('Vous êtes indisponible'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  testWidgets('the list is loaded again when the driver comes back', (
    tester,
  ) async {
    await open(tester);
    await openTab(tester, 'Profil');
    api.take('mission');
    await openTab(tester, 'Missions');
    expect(find.text('15,00${_nbsp}MAD'), findsNothing);
    expect(find.text('22,00${_nbsp}MAD'), findsOneWidget);
  });

  testWidgets('a new mission appears with the button', (tester) async {
    api.available = [];
    await open(tester);
    api.available = [missionModel()];
    await tap(tester, 'Actualiser');
    expect(find.text('15,00${_nbsp}MAD'), findsOneWidget);
  });

  testWidgets('an error can be retried', (tester) async {
    api.beforeSearch = () async => throw networkError;
    await open(tester);
    expect(find.text('Connexion impossible'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    api.beforeSearch = () async {};
    await tap(tester, 'Réessayer');
    expect(find.text('Missions proposées'), findsOneWidget);
  });

  testWidgets('refused missions do not hide those of the next page', (
    tester,
  ) async {
    api.available = [
      for (var i = 0; i < 21; i++)
        missionModel(id: '$i', proposedPrice: '${10 + i}.00'),
    ];
    final container = await open(tester);
    for (var i = 0; i < 20; i++) {
      container.read(appRouterProvider).go(AppRoutes.mission('$i'));
      await tester.pumpAndSettle();
      await tap(tester, 'Refuser');
    }
    expect(find.text('30,00${_nbsp}MAD'), findsOneWidget);
  });

  testWidgets('nobody transports their own book', (tester) async {
    api.deliveries = [deliveryAt('PENDING')];
    await open(tester, AppRoutes.mission('delivery'));
    expect(find.text('Mission indisponible'), findsOneWidget);
    await tap(tester, 'Voir les missions');
    expect(find.text('Missions proposées'), findsOneWidget);
  });

  testWidgets('accessibility: the screens of a driver', (tester) async {
    final semantics = tester.ensureSemantics();
    api.transported = [missionModel(id: 'ongoing', status: 'ASSIGNED')];
    final container = await open(tester);
    expect(
      tester.getSemantics(find.text('Disponible')),
      isSemantics(
        label: 'Disponible\nVous voyez les missions proposées.',
        isToggled: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('Livreur affecté')).label,
      '15,00${_nbsp}MAD\nFès\nvers\nRabat\nLivreur affecté',
    );
    for (final route in [AppRoutes.missions, AppRoutes.mission('mission')]) {
      container.read(appRouterProvider).go(route);
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    }
    semantics.dispose();
  });
}
