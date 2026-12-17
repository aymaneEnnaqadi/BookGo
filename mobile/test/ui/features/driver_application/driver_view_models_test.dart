import 'dart:async';

import 'package:bookgo/data/services/driver_api.dart';
import 'package:bookgo/domain/models/driver_profile.dart';
import 'package:bookgo/ui/features/driver_application/view_models/driver_application_view_model.dart';
import 'package:bookgo/ui/features/driver_application/view_models/driver_form_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_drivers.dart';
import '../../../support/fakes.dart';

void main() {
  late FakeDriverApi api;
  late ProviderContainer container;

  setUp(() {
    api = FakeDriverApi();
    container = ProviderContainer(
      overrides: [driverApiProvider.overrideWithValue(api)],
    );
    addTearDown(container.dispose);
    container
      ..listen(driverApplicationViewModelProvider, (_, _) {})
      ..listen(driverFormViewModelProvider, (_, _) {});
  });

  Future<DriverProfile?> load() =>
      container.read(driverApplicationViewModelProvider.future);
  DriverProfile? shown() =>
      container.read(driverApplicationViewModelProvider).value;
  Future<bool> apply([VehicleType? vehicle = VehicleType.car]) =>
      container.read(driverFormViewModelProvider.notifier).apply(vehicle);

  test('shows the new application without loading again', () async {
    expect(await load(), isNull);

    expect(await apply(), isTrue);

    expect(shown()!.status, ApplicationStatus.pending);
    expect(api.calls, ['getOwnProfile', 'apply CAR']);
  });

  test('sends nothing without a vehicle', () async {
    await load();

    expect(await apply(null), isFalse);

    expect(container.read(driverFormViewModelProvider).fieldErrors, {
      'vehicleType': 'Choisissez votre moyen de transport.',
    });
    expect(api.calls, ['getOwnProfile']);
  });

  test('a failed request can be sent again', () async {
    await load();
    api.beforeApply = () async => throw networkError;
    expect(await apply(), isFalse);
    expect(
      container.read(driverFormViewModelProvider).message,
      networkError.message,
    );
    expect(shown(), isNull);

    api.beforeApply = () async {};
    expect(await apply(), isTrue);
    expect(shown(), isNotNull);
  });

  test('two taps send one application', () async {
    await load();
    final answer = Completer<void>();
    api.beforeApply = () => answer.future;

    final first = apply();
    expect(await apply(), isFalse);
    answer.complete();

    expect(await first, isTrue);
    expect(api.calls.where((call) => call == 'apply CAR'), hasLength(1));
  });

  test('refresh shows the answer, or the error', () async {
    api.driver = pendingDriver;
    await load();
    final viewModel = container.read(
      driverApplicationViewModelProvider.notifier,
    );

    api.driver = rejectedDriver;
    await viewModel.refresh();
    expect(shown()!.status, ApplicationStatus.rejected);

    api.beforeGet = () async => throw networkError;
    await viewModel.refresh();
    expect(
      container.read(driverApplicationViewModelProvider).error,
      networkError,
    );
  });
}
