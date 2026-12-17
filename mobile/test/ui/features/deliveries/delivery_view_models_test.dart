import 'dart:async';

import 'package:bookgo/data/repositories/session_repository.dart';
import 'package:bookgo/data/services/borrowing_api.dart';
import 'package:bookgo/data/services/delivery_api.dart';
import 'package:bookgo/data/services/token_storage.dart';
import 'package:bookgo/domain/models/delivery.dart';
import 'package:bookgo/domain/models/money.dart';
import 'package:bookgo/ui/features/deliveries/view_models/cancel_delivery_view_model.dart';
import 'package:bookgo/ui/features/deliveries/view_models/confirm_delivery_view_model.dart';
import 'package:bookgo/ui/features/deliveries/view_models/delivery_code_view_model.dart';
import 'package:bookgo/ui/features/deliveries/view_models/delivery_request_view_model.dart';
import 'package:bookgo/ui/features/deliveries/view_models/delivery_tracking_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_books.dart';
import '../../../support/fake_borrowings.dart';
import '../../../support/fake_deliveries.dart';
import '../../../support/fakes.dart';

void main() {
  const address = '14, avenue Al Massira, Rabat';
  late FakeDeliveryApi api;
  late ProviderContainer container;

  setUp(() async {
    final borrowings = FakeBorrowingApi(FakeBookApi(const []), [
      borrowingModel(id: 'b', status: 'ACCEPTED'),
    ]);
    api = FakeDeliveryApi(borrowings: borrowings);
    container = ProviderContainer(
      overrides: [
        borrowingApiProvider.overrideWithValue(borrowings),
        deliveryApiProvider.overrideWithValue(api),
        tokenStorageProvider.overrideWithValue(
          FakeTokenStorage(token: salmaToken),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sessionRepositoryProvider.notifier).restore();
  });

  group('request', () {
    const outbound = (borrowingId: 'b', type: DeliveryType.outbound);
    final request = deliveryRequestViewModelProvider(outbound);
    final confirmation = confirmDeliveryViewModelProvider(outbound);

    Future<DeliveryRequestViewModel> load() async {
      container
        ..listen(request, (_, _) {})
        ..listen(confirmation, (_, _) {});
      await container.read(request.future);
      return container.read(request.notifier);
    }

    Money total() => container.read(request).requireValue.total;

    test('starts at the minimum and changes by one dirham', () async {
      final viewModel = await load();
      expect(total().toApi(), '10.00');
      viewModel
        ..raise()
        ..raise()
        ..lower();
      expect(total().toApi(), '11.00');
      viewModel
        ..lower()
        ..lower();
      expect(total().toApi(), '10.00');
    });

    test('a first error does not hide another one', () async {
      api.beforePrice = () async => throw networkError;
      api.borrowings!.beforeGet = () async => throw networkError;
      container.listen(request, (_, _) {});
      await expectLater(container.read(request.future), throwsException);
      expect(container.read(request).error, networkError);
    });

    test('an invalid address is not sent', () async {
      await load();
      for (final value in ['  ', 'x' * 301]) {
        expect(
          await container.read(confirmation.notifier).confirm(value),
          isNull,
        );
        expect(container.read(confirmation).fieldErrors.keys, [
          ConfirmDeliveryViewModel.address,
        ]);
      }
      expect(api.keys, isEmpty);
    });

    test('the new minimum replaces the total only when it is higher', () async {
      final viewModel = await load();
      viewModel
        ..raise()
        ..raise();
      api.minimumPrice = '11.50';
      await viewModel.refreshMinimum();
      expect(total().toApi(), '12.00');
      api.minimumPrice = '20.00';
      await viewModel.refreshMinimum();
      expect(total().toApi(), '20.00');
    });

    test('the user can leave while the request is sent', () async {
      await load();
      final answer = Completer<void>();
      api.beforeCreate = () => answer.future;
      final sending = container.read(confirmation.notifier).confirm(address);
      container
        ..invalidate(confirmation)
        ..invalidate(request);
      answer.complete();
      expect(await sending, isA<Delivery>());
    });
  });

  group('return', () {
    const way = (borrowingId: 'r', type: DeliveryType.returning);
    final request = deliveryRequestViewModelProvider(way);
    final confirmation = confirmDeliveryViewModelProvider(way);

    setUp(() {
      api.borrowings!.borrowings = [
        borrowingModel(
          id: 'r',
          status: 'BORROWED',
          bookStatus: 'BORROWED',
          outboundDeliveryId: 'outbound',
        ),
      ];
    });

    Future<DeliveryRequestViewModel> load() async {
      container
        ..listen(request, (_, _) {})
        ..listen(confirmation, (_, _) {});
      await container.read(request.future);
      return container.read(request.notifier);
    }

    test('asks for a return, never with the key of the delivery', () async {
      final viewModel = await load();
      expect(viewModel.key, isNot('outbound'));
      final delivery = await container
          .read(confirmation.notifier)
          .confirm(address);
      expect(delivery!.type, DeliveryType.returning);
      expect(api.calls.last, 'create RETURN 10.00 $address');
      expect(api.keys.single, viewModel.key);
      expect(api.borrowings!.borrowings.single.status, 'RETURNING');
    });

    test('a cut request keeps the reserved return', () async {
      api.borrowings!.link('r', 'reserved', isReturn: true);
      expect((await load()).key, 'reserved');
    });
  });

  group('cancel', () {
    const key = (borrowingId: 'b', id: 'delivery');
    final tracking = deliveryTrackingViewModelProvider(key);
    final cancellation = cancelDeliveryViewModelProvider(key);

    Future<Delivery> cancel() async {
      container
        ..listen(tracking, (_, _) {})
        ..listen(cancellation, (_, _) {});
      await container.read(tracking.future);
      await container.read(cancellation.notifier).cancel();
      return container.read(tracking).requireValue;
    }

    test('shows the cancelled delivery', () async {
      api.deliveries = [deliveryModel(id: 'delivery', borrowingId: 'b')];
      api.borrowings!.link('b', 'delivery');
      expect((await cancel()).status, DeliveryStatus.cancelled);
      expect(api.borrowings!.borrowings.single.outboundDeliveryId, isNull);
      expect(container.read(cancellation).message, isNull);
    });

    test('a driver who accepted meanwhile is shown with the refusal', () async {
      api.deliveries = [deliveryAt('PENDING')];
      api.beforeCancel = () async => api.deliveries = [deliveryAt('ASSIGNED')];
      expect((await cancel()).status, DeliveryStatus.assigned);
      expect(
        container.read(cancellation).message,
        invalidDeliveryState.message,
      );
    });
  });

  group('tracking', () {
    final tracking = deliveryTrackingViewModelProvider((
      borrowingId: 'b',
      id: 'delivery',
    ));

    Future<Delivery> load() {
      container.listen(tracking, (_, _) {});
      return container.read(tracking.future);
    }

    test('shows the delivery of a participant only', () async {
      api.deliveries = [deliveryAt('ASSIGNED')];
      expect((await load()).driverName, 'Nadia Tazi');

      api.deliveries = [
        deliveryModel(id: 'delivery', recipientId: 'someone else'),
      ];
      container.invalidate(tracking);
      await expectLater(load(), throwsException);
    });

    test('a driver who only sees the summary has nothing to follow', () async {
      api.available = [missionModel(id: 'delivery')];
      await expectLater(load(), throwsException);
    });

    test('says when the request was cut', () async {
      api.borrowings!.link('b', 'delivery');
      await expectLater(
        load(),
        throwsA(
          isA<UnconfirmedDelivery>().having(
            (error) => error.type,
            'type',
            DeliveryType.outbound,
          ),
        ),
      );
    });

    test('also when a return request was cut', () async {
      api.borrowings!.borrowings = [
        borrowingModel(
          id: 'b',
          status: 'BORROWED',
          returnDeliveryId: 'delivery',
        ),
      ];
      await expectLater(
        load(),
        throwsA(
          isA<UnconfirmedDelivery>().having(
            (error) => error.type,
            'type',
            DeliveryType.returning,
          ),
        ),
      );
    });

    test('refreshing also reads the code again', () async {
      api.deliveries = [deliveryAt('ASSIGNED')];
      await load();
      final code = deliveryCodeViewModelProvider((
        id: 'delivery',
        operation: CodeOperation.delivery,
      ));
      api.beforeCode = () async => throw networkError;
      container.listen(code, (_, _) {});
      await expectLater(container.read(code.future), throwsException);

      api.beforeCode = () async {};
      await container.read(tracking.notifier).refresh();
      expect(await container.read(code.future), '730264');
    });
  });
}
