import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_books.dart';
import '../support/fake_borrowings.dart';
import '../support/fake_deliveries.dart';
import '../support/fake_drivers.dart';
import '../support/fake_incidents.dart';
import '../support/fakes.dart';
import '../support/pump_app.dart';

const _nbsp = '\u00A0';
const _address = '14, avenue Al Massira, Agdal, Rabat';

// Milestone 8: the return, the cancellation and the reports.
void main() {
  late FakeBorrowingApi borrowings;
  late FakeDeliveryApi api;
  late FakeIncidentApi incidents;

  setUp(() {
    borrowings = FakeBorrowingApi(FakeBookApi(const []), [
      borrowingModel(
        id: 'b',
        bookStatus: 'BORROWED',
        status: 'BORROWED',
        acceptedAt: '2026-12-15T12:00:00Z',
        borrowedAt: '2026-12-16T12:00:00Z',
        outboundDeliveryId: 'outbound',
      ),
    ]);
    api = FakeDeliveryApi(
      borrowings: borrowings,
      drivers: FakeDriverApi(availableDriver),
    );
    incidents = FakeIncidentApi();
  });

  Future<ProviderContainer> open(
    WidgetTester tester,
    String route, {
    bool isDriver = false,
  }) async {
    final container = await pumpApp(
      tester,
      deliveries: api,
      incidents: incidents,
      storage: FakeTokenStorage(
        token: isDriver ? salmaDriverToken : salmaToken,
        email: salma.email,
      ),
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

  Future<void> organizeReturn(WidgetTester tester) async {
    await tap(tester, 'Organiser le retour');
    expect(find.text('Chez Youssef Amrani'), findsOneWidget);
    await fill(tester, {'Votre adresse': _address});
    await tap(tester, 'Confirmer pour 10,00${_nbsp}MAD');
  }

  testWidgets('TEST-09: organizes the return, then follows it', (tester) async {
    final container = await open(tester, AppRoutes.borrowing('b'));
    await organizeReturn(tester);

    expect(api.calls, contains('create RETURN 10.00 $_address'));
    expect(find.text('Retour demandé'), findsOneWidget);
    expect(find.text('Retour vers Youssef Amrani'), findsOneWidget);
    expect(find.text('Un livreur doit accepter'), findsOneWidget);

    container.read(appRouterProvider).go(AppRoutes.borrowing('b'));
    await tester.pumpAndSettle();
    expect(find.text('Le retour est organisé'), findsOneWidget);
    expect(find.text('Organiser le retour'), findsNothing);
    await tap(tester, 'Suivre le retour');
    expect(find.text('Retour demandé'), findsOneWidget);
  });

  testWidgets('a return without driver can be cancelled', (tester) async {
    final container = await open(tester, AppRoutes.borrowing('b'));
    await organizeReturn(tester);

    await tap(tester, 'Annuler le retour');
    expect(find.text('Annuler ce retour ?'), findsOneWidget);
    await tap(tester, 'Garder le retour');
    expect(api.calls, isNot(contains('cancel')));

    await tap(tester, 'Annuler le retour');
    await tap(tester, 'Annuler le retour');
    expect(api.calls, contains('cancel'));
    expect(find.text('Retour annulé'), findsOneWidget);
    expect(find.text('Annuler le retour'), findsNothing);

    container.read(appRouterProvider).go(AppRoutes.borrowing('b'));
    await tester.pumpAndSettle();
    expect(find.text('Organiser le retour'), findsOneWidget);
  });

  testWidgets('a cancelled delivery frees the borrowing', (tester) async {
    borrowings.borrowings = [
      borrowingModel(id: 'b', bookStatus: 'RESERVED', status: 'ACCEPTED'),
    ];
    final container = await open(tester, AppRoutes.organizeDelivery('b'));
    await fill(tester, {'Votre adresse': _address});
    await tap(tester, 'Confirmer pour 10,00${_nbsp}MAD');
    final key = api.keys.single;

    await tap(tester, 'Annuler la livraison');
    expect(find.text('Annuler cette livraison ?'), findsOneWidget);
    await tap(tester, 'Annuler la livraison');
    expect(find.text('Livraison annulée'), findsOneWidget);
    expect(container.read(appRouterProvider).state.uri.path, endsWith(key));

    await tap(tester, "Voir l'emprunt");
    expect(find.text("Annuler l'emprunt"), findsOneWidget);
    expect(find.text('Organiser la livraison'), findsOneWidget);
  });

  testWidgets('a driver who accepted meanwhile is shown', (tester) async {
    api.deliveries = [deliveryAt('PENDING')];
    await open(tester, AppRoutes.delivery('b', 'delivery'));
    api.beforeCancel = () async => api.deliveries = [deliveryAt('ASSIGNED')];

    await tap(tester, 'Annuler la livraison');
    await tap(tester, 'Annuler la livraison');
    expect(find.text(invalidDeliveryState.message), findsOneWidget);
    expect(find.text('Votre code de livraison'), findsOneWidget);
    expect(find.text('Signaler un problème'), findsOneWidget);
  });

  testWidgets('reports a problem about the borrowing', (tester) async {
    await open(tester, AppRoutes.borrowing('b'));
    await tap(tester, 'Signaler un problème');
    expect(find.text('Emprunt de La Boîte à merveilles'), findsOneWidget);

    await tap(tester, 'Envoyer le signalement');
    expect(find.text('Choisissez un motif.'), findsOneWidget);
    expect(incidents.calls, isNot(contains(startsWith('report'))));

    await tap(tester, 'Choisissez un motif');
    await tap(tester, 'Livre abîmé');
    await fill(tester, {'Description': ' La couverture est déchirée. '});
    await tap(tester, 'Envoyer le signalement');
    expect(
      incidents.calls,
      contains('report - BOOK_DAMAGED La couverture est déchirée.'),
    );
    expect(find.text('Signalement envoyé'), findsOneWidget);
    expect(find.text('Signalement ouvert'), findsOneWidget);
    expect(find.text('Choisissez un motif'), findsOneWidget);
  });

  testWidgets('a member reports about a delivery from M08', (tester) async {
    api.deliveries = [deliveryAt('IN_TRANSIT')];
    await open(tester, AppRoutes.delivery('b', 'delivery'));
    await tap(tester, 'Signaler un problème');
    expect(find.text('Livraison de La Boîte à merveilles'), findsOneWidget);

    await tap(tester, 'Choisissez un motif');
    await tap(tester, 'Retard');
    await fill(tester, {'Description': 'Toujours rien.'});
    await tap(tester, 'Envoyer le signalement');
    expect(incidents.calls, contains('report delivery DELAY Toujours rien.'));
  });

  testWidgets('the driver reports from L03', (tester) async {
    api
      ..deliveries = [transportedAt('PICKED_UP')]
      ..transported = [missionModel(status: 'PICKED_UP')];
    await open(tester, AppRoutes.mission('mission'), isDriver: true);
    await tap(tester, 'Signaler un problème');
    expect(find.text('Livraison de La Boîte à merveilles'), findsOneWidget);

    await tap(tester, 'Choisissez un motif');
    await tap(tester, 'Personne absente');
    await fill(tester, {'Description': "Personne à l'adresse."});
    await tap(tester, 'Envoyer le signalement');
    expect(
      incidents.calls,
      contains("report mission PERSON_ABSENT Personne à l'adresse."),
    );
  });

  testWidgets('accessibility: the return and the report', (tester) async {
    final semantics = tester.ensureSemantics();
    api.deliveries = [returnModel(id: 'delivery', borrowingId: 'b')];
    incidents.incidents = [
      incidentModel(borrowingId: 'b', status: 'RESOLVED', resolution: 'Fait.'),
    ];
    final container = await open(tester, AppRoutes.borrowing('b'));
    for (final route in [
      AppRoutes.organizeReturn('b'),
      AppRoutes.delivery('b', 'delivery'),
      AppRoutes.report(AppRoutes.borrowing('b')),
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
