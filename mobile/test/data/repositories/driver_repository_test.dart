import 'package:bookgo/data/repositories/driver_repository.dart';
import 'package:bookgo/data/services/api_client.dart';
import 'package:bookgo/data/services/token_storage.dart';
import 'package:bookgo/domain/models/app_exception.dart';
import 'package:bookgo/domain/models/driver_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_drivers.dart';
import '../../support/fake_server.dart';
import '../../support/fakes.dart';

const _driver = {
  'id': '40000000-0000-4000-8000-000000000001',
  'userId': '10000000-0000-4000-8000-000000000001',
  'vehicleType': 'CAR',
  'applicationStatus': 'REJECTED',
  'available': false,
  'rejectionReason': 'Numéro injoignable.',
};

void main() {
  late FakeServer server;
  late DriverRepository drivers;

  setUp(() {
    server = FakeServer(_driver);
    final container = ProviderContainer(
      overrides: [
        tokenStorageProvider.overrideWithValue(FakeTokenStorage(token: 'jwt')),
      ],
    );
    addTearDown(container.dispose);
    container.read(dioProvider).httpClientAdapter = server;
    drivers = container.read(driverRepositoryProvider);
  });

  test('reads every field of the profile', () async {
    final profile = (await drivers.getOwnProfile())!;

    expect(server.request.method, 'GET');
    expect(server.request.path, '/drivers/me');
    expect(profile.vehicleType, VehicleType.car);
    expect(profile.status, ApplicationStatus.rejected);
    expect(profile.isAvailable, isFalse);
    expect(profile.rejectionReason, 'Numéro injoignable.');
  });

  test('a member who never applied has no profile', () async {
    server
      ..status = 404
      ..answer = {'code': 'NOT_FOUND', 'message': 'Aucune candidature.'};

    expect(await drivers.getOwnProfile(), isNull);
  });

  test('other errors are not hidden', () async {
    server
      ..status = 403
      ..answer = {'code': 'ACCOUNT_INACTIVE', 'message': 'Compte suspendu.'};

    await expectLater(drivers.getOwnProfile(), throwsA(isA<AppException>()));
    await expectLater(
      drivers.apply(VehicleType.car),
      throwsA(isA<AppException>()),
    );
  });

  test('apply sends the field of the contract', () async {
    server
      ..status = 201
      ..answer = {
        ..._driver,
        'applicationStatus': 'PENDING',
        'rejectionReason': null,
      };

    final profile = await drivers.apply(VehicleType.motorcycle);

    expect(server.request.method, 'POST');
    expect(server.request.path, '/drivers/apply');
    expect(server.request.data, {'vehicleType': 'MOTORCYCLE'});
    expect(profile.status, ApplicationStatus.pending);
    expect(profile.rejectionReason, isNull);
  });

  test('the availability kept by the server is returned', () async {
    server.answer = {..._driver, 'available': true};

    expect(await drivers.setAvailable(isAvailable: true), isTrue);
    expect(server.request.method, 'PATCH');
    expect(server.request.path, '/drivers/availability');
    expect(server.request.data, {'available': true});
  });

  test('an application already sent is returned', () async {
    final api = FakeDriverApi(pendingDriver);

    final profile = await DriverRepository(api).apply(VehicleType.car);

    expect(profile.vehicleType, VehicleType.motorcycle);
    expect(profile.status, ApplicationStatus.pending);
    expect(api.calls, ['apply CAR', 'getOwnProfile']);
  });
}
