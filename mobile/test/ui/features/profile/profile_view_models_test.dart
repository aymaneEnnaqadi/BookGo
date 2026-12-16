import 'package:bookgo/data/services/account_api.dart';
import 'package:bookgo/data/services/token_storage.dart';
import 'package:bookgo/ui/features/profile/view_models/edit_profile_view_model.dart';
import 'package:bookgo/ui/features/profile/view_models/profile_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';

void main() {
  late FakeAccountApi api;
  late ProviderContainer container;

  setUp(() {
    api = FakeAccountApi();
    container = ProviderContainer(
      overrides: [
        accountApiProvider.overrideWithValue(api),
        tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
      ],
    );
    addTearDown(container.dispose);
    container
      ..listen(profileViewModelProvider, (_, _) {})
      ..listen(editProfileViewModelProvider, (_, _) {});
  });

  Future<bool> save({String fullName = 'Salma B.'}) => container
      .read(editProfileViewModelProvider.notifier)
      .save(
        fullName: fullName,
        email: 'salma.bennani@example.com',
        phone: '+212661234567',
      );

  test('loads the profile again after an error', () async {
    api.onGetProfile = () async => throw networkError;
    container.read(profileViewModelProvider.notifier).reload();
    await expectLater(
      container.read(profileViewModelProvider.future),
      throwsA(networkError),
    );

    api.onGetProfile = () async => salma;
    container.read(profileViewModelProvider.notifier).reload();
    final user = await container.read(profileViewModelProvider.future);
    expect(user.fullName, 'Salma Bennani');
  });

  test('a saved change is visible without loading again', () async {
    await container.read(profileViewModelProvider.future);

    expect(await save(), isTrue);

    expect(
      container.read(profileViewModelProvider).value!.fullName,
      'Salma B.',
    );
    expect(api.calls.where((c) => c == 'getProfile'), hasLength(1));
  });

  test('a refused change leaves the profile as it was', () async {
    await container.read(profileViewModelProvider.future);
    api.onUpdate = (_) => throw emailTaken;

    expect(await save(fullName: ''), isFalse);
    expect(await save(), isFalse);

    expect(container.read(editProfileViewModelProvider).fieldErrors, {
      'email': emailTaken.message,
    });
    expect(
      container.read(profileViewModelProvider).value!.fullName,
      'Salma Bennani',
    );
  });
}
