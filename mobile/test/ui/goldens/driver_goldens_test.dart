@TestOn('mac-os')
library;

import 'dart:async';

import 'package:bookgo/data/models/driver_model.dart';
import 'package:bookgo/ui/core/router/app_router.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_drivers.dart';
import '../../support/fakes.dart';
import '../../support/golden.dart';

GoldenSteps _go(String route, [List<String> taps = const []]) =>
    (tester, container) async {
      container.read(appRouterProvider).go(route);
      await tester.pumpAndSettle();
      for (final text in taps) {
        await tapText(tester, text);
      }
    };

void _golden(
  String name, {
  DriverModel? driver,
  void Function(FakeDriverApi api)? server,
  String route = AppRoutes.driverApplication,
  List<String> taps = const [],
  bool isDriver = false,
  bool isAnimated = false,
}) => golden(
  name,
  signedIn: true,
  isDriver: isDriver,
  accounts: () => FakeAccountApi()..onGetProfile = () async => fatima,
  drivers: () {
    final api = FakeDriverApi(driver);
    server?.call(api);
    return api;
  },
  steps: _go(route, taps),
  isAnimated: isAnimated,
);

void main() {
  final never = Completer<Never>().future;
  const send = 'Envoyer ma candidature';

  _golden('M09-normal');
  _golden('M09-rempli', taps: ['Moto ou scooter']);
  _golden('M09-champ-invalide', taps: [send]);
  _golden(
    'M09-envoi',
    server: (api) => api.beforeApply = () => never,
    taps: ['Moto ou scooter', send],
    isAnimated: true,
  );
  _golden(
    'M09-erreur-envoi',
    server: (api) => api.beforeApply = () async => throw networkError,
    taps: ['Moto ou scooter', send],
  );
  _golden('M09-en-attente', driver: pendingDriver);
  _golden('M09-refusee', driver: rejectedDriver);
  _golden(
    'M09-refusee-sans-motif',
    driver: const DriverModel(
      vehicleType: 'CAR',
      applicationStatus: 'REJECTED',
    ),
  );
  _golden('M09-approuvee', driver: approvedDriver);
  _golden('M09-chargement', server: (api) => api.beforeGet = () => never);
  _golden(
    'M09-erreur',
    server: (api) => api.beforeGet = () async => throw networkError,
  );

  _golden(
    'S03-livreur-espace-membre',
    isDriver: true,
    route: AppRoutes.profile,
  );
  _golden(
    'S03-livreur-espace-livreur',
    isDriver: true,
    route: AppRoutes.driverSpaceProfile,
  );
  _golden('L01-vide', isDriver: true, route: AppRoutes.missions);
  _golden('L04-vide', isDriver: true, route: AppRoutes.missionHistory);
}
