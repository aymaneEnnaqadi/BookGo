import 'dart:async';

import 'package:bookgo/data/repositories/session_repository.dart';
import 'package:bookgo/data/services/delivery_api.dart';
import 'package:bookgo/data/services/driver_api.dart';
import 'package:bookgo/data/services/token_storage.dart';
import 'package:bookgo/domain/models/delivery.dart';
import 'package:bookgo/ui/features/missions/view_models/driver_home_view_model.dart';
import 'package:bookgo/ui/features/missions/view_models/mission_answer_view_model.dart';
import 'package:bookgo/ui/features/missions/view_models/mission_detail_view_model.dart';
import 'package:bookgo/ui/features/missions/view_models/mission_list_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_books.dart';
import '../../../support/fake_deliveries.dart';
import '../../../support/fake_drivers.dart';
import '../../../support/fakes.dart';

void main() {
  late FakeDeliveryApi api;
  late ProviderContainer container;

  setUp(() async {
    api = FakeDeliveryApi(
      drivers: FakeDriverApi(availableDriver),
      available: [
        missionModel(),
        missionModel(id: 'second'),
      ],
    );
    container = ProviderContainer(
      overrides: [
        driverApiProvider.overrideWithValue(api.drivers!),
        deliveryApiProvider.overrideWithValue(api),
        tokenStorageProvider.overrideWithValue(
          FakeTokenStorage(token: salmaDriverToken),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sessionRepositoryProvider.notifier).restore();
  });

  Future<List<String>> ids() async {
    container.listen(missionListViewModelProvider, (_, _) {});
    final list = await container.read(missionListViewModelProvider.future);
    return [for (final mission in list.items) mission.id];
  }

  Future<void> change({required bool isAvailable}) async {
    container.listen(availabilityViewModelProvider, (_, _) {});
    await container
        .read(availabilityViewModelProvider.notifier)
        .change(isAvailable: isAvailable);
    // The list learns it just after.
    await Future<void>.delayed(Duration.zero);
  }

  test('the list follows the switch', () async {
    expect(await ids(), ['mission', 'second']);
    await change(isAvailable: false);
    expect(await ids(), isEmpty);
    await change(isAvailable: true);
    expect(await ids(), hasLength(2));
  });

  test('a second change is ignored while the first is sent', () async {
    await ids();
    final answer = Completer<void>();
    api.drivers!.beforeSetAvailable = () => answer.future;
    final first = change(isAvailable: false);
    await change(isAvailable: false);
    answer.complete();
    await first;
    expect(
      api.drivers!.calls.where((call) => call.startsWith('setAvailable')),
      hasLength(1),
    );
  });

  test('the list keeps the reason of an error', () async {
    api.drivers!.beforeGet = () async => throw networkError;
    container.listen(missionListViewModelProvider, (_, _) {});
    await expectLater(
      container.read(missionListViewModelProvider.future),
      throwsException,
    );
    expect(container.read(missionListViewModelProvider).error, networkError);
  });

  group('answer', () {
    final detail = missionDetailViewModelProvider('mission');
    final answer = missionAnswerViewModelProvider('mission');

    Future<MissionAnswerViewModel> open() async {
      await ids();
      container
        ..listen(detail, (_, _) {})
        ..listen(answer, (_, _) {});
      await container.read(detail.future);
      return container.read(answer.notifier);
    }

    test('an accepted mission shows its addresses', () async {
      expect(await (await open()).accept(), isTrue);
      expect(container.read(detail).requireValue, isA<Delivery>());
      expect(await ids(), ['second']);
      final home = await container.read(driverHomeViewModelProvider.future);
      expect(home.ongoing.single.id, 'mission');
    });

    test('a refused mission leaves the list', () async {
      expect(await (await open()).refuse(), isTrue);
      expect(await ids(), ['second']);
      expect(api.available, hasLength(2));
    });

    test('a mission taken by another driver leaves the list', () async {
      final viewModel = await open();
      api.take('mission');
      expect(await viewModel.accept(), isFalse);
      expect(
        container.read(answer).errorCode,
        MissionAnswerViewModel.alreadyAssigned,
      );
      expect(await ids(), ['second']);
    });

    test('the user can leave while the answer is sent', () async {
      final viewModel = await open();
      final wait = Completer<void>();
      api.beforeAnswer = () => wait.future;
      final sending = viewModel.accept();
      container
        ..invalidate(answer)
        ..invalidate(detail);
      wait.complete();
      await sending;
      expect(api.calls, contains('accept'));
    });
  });
}
