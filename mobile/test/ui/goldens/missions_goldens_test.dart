@TestOn('mac-os')
library;

import 'dart:async';

import 'package:bookgo/data/models/delivery_model.dart';
import 'package:bookgo/data/models/driver_model.dart';
import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_deliveries.dart';
import '../../support/fake_drivers.dart';
import '../../support/fakes.dart';
import '../../support/golden.dart';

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
      ongoing: [if (hasOngoing) _ongoing],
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
  _golden('L02-acceptee', route: l02, taps: accept);
  _golden(
    'L02-chargement',
    route: l02,
    server: (api) => api.beforeGet = () => never,
  );
  _golden('L02-erreur', route: l02, server: (api) => api.beforeGet = fail);
  _golden('L02-introuvable', route: AppRoutes.mission('unknown'));
}
