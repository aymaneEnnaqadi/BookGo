@TestOn('mac-os')
library;

import 'dart:async';

import 'package:bookgo/data/models/delivery_model.dart';
import 'package:bookgo/data/models/driver_model.dart';
import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_books.dart';
import '../../support/fake_deliveries.dart';
import '../../support/fake_drivers.dart';
import '../../support/fakes.dart';
import '../../support/golden.dart';
import '../../support/pump_app.dart';

// The missions of the mockups.
final _missions = [
  missionModel(),
  missionModel(
    id: '2',
    type: 'RETURN',
    proposedPrice: '10.00',
    pickup: 'Casablanca',
    destination: 'Mohammédia',
  ),
  missionModel(
    id: '3',
    proposedPrice: '22.00',
    pickup: null,
    destination: 'Béni Mellal',
  ),
  missionModel(
    id: '4',
    proposedPrice: '12.00',
    pickup: null,
    destination: null,
  ),
];

final _ongoing = missionModel(
  id: 'ongoing',
  proposedPrice: '18.00',
  status: 'ASSIGNED',
  pickup: 'Meknès',
  destination: 'Fès',
);

void _golden(
  String name, {
  DriverModel driver = availableDriver,
  List<DeliverySummaryModel>? missions,
  bool hasOngoing = false,
  void Function(FakeDeliveryApi api)? server,
  String route = AppRoutes.missions,
  List<String> taps = const [],
  bool isAnimated = false,
}) => golden(
  name,
  isDriver: true,
  deliveries: () {
    final api = FakeDeliveryApi(
      drivers: FakeDriverApi(driver),
      available: missions ?? _missions,
      transported: [if (hasOngoing) _ongoing],
    );
    server?.call(api);
    return api;
  },
  steps: (tester, container) async {
    container.read(appRouterProvider).go(route);
    await tester.pumpAndSettle();
    for (final text in taps) {
      await tapText(tester, text);
    }
  },
  isAnimated: isAnimated,
);

/// L03 at [status], after [write] in the field and [tapped].
void _step(
  String name,
  String status, {
  Map<String, String> write = const {},
  List<String> tapped = const [],
  void Function(FakeDeliveryApi api)? server,
  bool isReturn = false,
  bool isAnimated = false,
}) => golden(
  'L03-$name',
  isDriver: true,
  deliveries: () {
    final api = FakeDeliveryApi(
      drivers: FakeDriverApi(availableDriver),
      deliveries: [
        isReturn ? _returnAt(status) : transportedAt(status, isCollected: true),
      ],
    );
    server?.call(api);
    return api;
  },
  steps: (tester, container) async {
    container.read(appRouterProvider).go(AppRoutes.mission('mission'));
    await tester.pumpAndSettle();
    await fill(tester, write);
    FocusManager.instance.primaryFocus?.unfocus();
    for (final text in tapped) {
      await tester.pumpAndSettle();
      await tapText(tester, text);
    }
  },
  isAnimated: isAnimated,
);

/// Return to Youssef of the book that Karim borrowed, transported by [salma].
DeliveryModel _returnAt(String status) {
  final step = const [
    'ASSIGNED',
    'PICKED_UP',
    'IN_TRANSIT',
    'DELIVERED',
  ].indexOf(status);
  return deliveryModel(
    id: 'mission',
    type: 'RETURN',
    senderId: karimId,
    senderName: 'Karim Alaoui',
    recipientId: youssefId,
    recipientName: 'Youssef Amrani',
    payerId: karimId,
    driverName: salma.fullName,
    pickupAddress: '14, avenue Al Massira, Agdal, Rabat',
    destinationAddress: '12, rue Ibn Batouta, Fès',
    status: status,
    assignedAt: '2026-12-17T10:40:00',
    pickedUpAt: step >= 1 ? '2026-12-17T14:05:00' : null,
    deliveredAt: step >= 3 ? '2026-12-17T16:20:00' : null,
  );
}

void _transport() {
  final never = Completer<Never>().future;
  Future<void> fail() async => throw networkError;
  const code = {'Code de collecte': '417905'};
  const collect = ['Valider la collecte'];
  const report = 'Déclarer un échec';

  _step('normal', 'ASSIGNED');
  _step('code-saisi', 'ASSIGNED', write: code);
  _step(
    'envoi',
    'ASSIGNED',
    write: code,
    tapped: collect,
    server: (api) => api.beforeAnswer = () => never,
    isAnimated: true,
  );
  _step('code-incorrect', 'ASSIGNED', write: code, tapped: collect);
  _step(
    'code-manquant',
    'ASSIGNED',
    write: const {'Code de collecte': '417'},
    tapped: collect,
  );
  _step(
    'erreur-envoi',
    'ASSIGNED',
    write: code,
    tapped: collect,
    server: (api) => api.beforeAnswer = fail,
  );
  _step(
    'code-bloque',
    'ASSIGNED',
    write: code,
    tapped: collect,
    server: (api) => api.wrongCodes['PICKUP'] = 4,
  );
  _step('depart', 'PICKED_UP');
  _step('remise', 'IN_TRANSIT');
  _step(
    'remise-code-bloque',
    'IN_TRANSIT',
    write: const {'Code de livraison': '417905'},
    tapped: const ['Valider la remise'],
    server: (api) => api.wrongCodes['DELIVERY'] = 4,
  );
  _step('paiement', 'DELIVERED');
  _step('retour-collecte', 'ASSIGNED', isReturn: true);
  _step('retour-paiement', 'DELIVERED', isReturn: true);
  _step('terminee', 'COMPLETED');
  _step('echec', 'FAILED');
  _step('declarer-echec', 'ASSIGNED', tapped: const [report]);
  _step(
    'declarer-echec-motif-manquant',
    'ASSIGNED',
    tapped: const [report, "Déclarer l'échec"],
  );
  // While it loads, nothing says whether the mission is L02 or L03: both have
  // the pictures of L02.
}

void _history() {
  const route = AppRoutes.missionHistory;
  final never = Completer<Never>().future;
  _golden(
    'L04-normal',
    route: route,
    server: (api) => api.transported = [
      missionModel(status: 'COMPLETED'),
      missionModel(
        id: '2',
        type: 'RETURN',
        proposedPrice: '10.00',
        status: 'FAILED',
        pickup: 'Casablanca',
        destination: 'Mohammédia',
      ),
      missionModel(
        id: '3',
        proposedPrice: '22.00',
        status: 'COMPLETED',
        pickup: null,
        destination: 'Béni Mellal',
      ),
      missionModel(
        id: '4',
        proposedPrice: '12.00',
        status: 'COMPLETED',
        pickup: null,
        destination: null,
      ),
      missionModel(
        id: '5',
        type: 'RETURN',
        proposedPrice: '18.00',
        status: 'COMPLETED',
        pickup: 'Meknès',
        destination: 'Fès',
      ),
    ],
  );
  _golden('L04-vide', route: route);
  _golden(
    'L04-chargement',
    route: route,
    server: (api) => api.beforeSearch = () => never,
  );
  _golden(
    'L04-erreur',
    route: route,
    server: (api) => api.beforeSearch = () async => throw networkError,
  );
}

void main() {
  final never = Completer<Never>().future;
  Future<void> fail() async => throw networkError;
  const toggle = ['Disponible'];

  _golden('L01-normal');
  _golden('L01-mission-en-cours', hasOngoing: true);
  _golden('L01-indisponible', driver: approvedDriver);
  _golden(
    'L01-indisponible-mission-en-cours',
    driver: approvedDriver,
    hasOngoing: true,
  );
  _golden('L01-vide', missions: const []);
  _golden(
    'L01-changement-en-cours',
    server: (api) => api.drivers!.beforeSetAvailable = () => never,
    taps: toggle,
  );
  _golden(
    'L01-erreur-disponibilite',
    driver: approvedDriver,
    server: (api) => api.drivers!.beforeSetAvailable = fail,
    taps: toggle,
  );
  _golden('L01-chargement', server: (api) => api.beforeSearch = () => never);
  _golden('L01-erreur', server: (api) => api.beforeSearch = fail);

  final l02 = AppRoutes.mission('mission');
  const accept = ['Accepter la mission'];
  _golden('L02-normal', route: l02);
  _golden('L02-zones-inconnues', route: AppRoutes.mission('4'));
  _golden('L02-une-zone-connue', route: AppRoutes.mission('3'));
  _golden(
    'L02-envoi',
    route: l02,
    server: (api) => api.beforeAnswer = () => never,
    taps: accept,
    isAnimated: true,
  );
  _golden(
    'L02-erreur-envoi',
    route: l02,
    server: (api) => api.beforeAnswer = fail,
    taps: accept,
  );
  _golden(
    'L02-deja-prise',
    route: l02,
    server: (api) => api.beforeAnswer = () async => api.take('mission'),
    taps: accept,
  );
  _golden(
    'L02-indisponible',
    route: l02,
    server: (api) => api.beforeAnswer = () async => throw driverUnavailable,
    taps: accept,
  );
  _golden(
    'L02-chargement',
    route: l02,
    server: (api) => api.beforeGet = () => never,
  );
  _golden('L02-erreur', route: l02, server: (api) => api.beforeGet = fail);
  _golden('L02-introuvable', route: AppRoutes.mission('unknown'));

  _transport();
  _history();
}
