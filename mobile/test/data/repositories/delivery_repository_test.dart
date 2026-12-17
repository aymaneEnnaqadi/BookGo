import 'package:bookgo/data/repositories/borrowing_repository.dart';
import 'package:bookgo/data/repositories/delivery_repository.dart';
import 'package:bookgo/data/repositories/session_repository.dart';
import 'package:bookgo/data/services/api_client.dart';
import 'package:bookgo/data/services/token_storage.dart';
import 'package:bookgo/domain/models/app_exception.dart';
import 'package:bookgo/domain/models/delivery.dart';
import 'package:bookgo/domain/models/money.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_books.dart';
import '../../support/fake_server.dart';
import '../../support/fakes.dart';

const _summary = {
  'id': '40000000-0000-4000-8000-000000000001',
  'type': 'OUTBOUND',
  'proposedPrice': '15.00',
  'currency': 'MAD',
  'pickupCityOrArea': 'Fès',
  'destinationCityOrArea': null,
  'status': 'PENDING',
};

const _delivery = {
  'id': '40000000-0000-4000-8000-000000000001',
  'borrowingId': '30000000-0000-4000-8000-000000000001',
  'type': 'OUTBOUND',
  'bookTitle': 'Atomic Habits',
  'senderId': youssefId,
  'senderName': 'Youssef Amrani',
  'recipientId': '10000000-0000-4000-8000-000000000001',
  'recipientName': 'Salma Bennani',
  'payerId': '10000000-0000-4000-8000-000000000001',
  'driverId': null,
  'driverName': null,
  'pickupAddress': 'Agdal, Rabat',
  'destinationAddress': 'El Menzah, Rabat',
  'minimumPrice': '10.00',
  'proposedPrice': '15.00',
  'currency': 'MAD',
  'status': 'ASSIGNED',
  'paymentStatus': 'PENDING',
  'createdAt': '2026-12-17T10:12:00.123456Z',
  'assignedAt': '2026-12-17T10:40:00Z',
  'pickedUpAt': null,
  'deliveredAt': null,
  'completedAt': null,
};

void main() {
  late FakeServer server;
  late ProviderContainer container;

  DeliveryRepository deliveries() => container.read(deliveryRepositoryProvider);
  (int, int) changes() => (
    container.read(deliveryChangesProvider),
    container.read(borrowingChangesProvider),
  );
  void refuseWith(int status, String code) => server
    ..status = status
    ..answer = {'code': code, 'message': 'Refus.'};

  setUp(() async {
    server = FakeServer(_delivery);
    container = ProviderContainer(
      overrides: [
        tokenStorageProvider.overrideWithValue(
          FakeTokenStorage(token: salmaToken),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(dioProvider).httpClientAdapter = server;
    await container.read(sessionRepositoryProvider.notifier).restore();
  });

  test('reads the minimum price', () async {
    server.answer = {
      'minimumPrice': '10.00',
      'currency': 'MAD',
      'updatedAt': '2026-12-17T10:12:00Z',
    };
    expect(await deliveries().getMinimumPrice(), Money.parse('10.00'));
    expect(server.request.path, '/pricing');
  });

  Future<Delivery> organize({DeliveryType type = DeliveryType.outbound}) =>
      deliveries().organize(
        key: 'the-key',
        borrowingId: 'b',
        type: type,
        address: '  El Menzah, Rabat ',
        price: Money.parse('15.00'),
      );

  test('organizes with the fields and the header of the contract', () async {
    server.status = 201;
    final delivery = await organize();

    expect(server.request.method, 'POST');
    expect(server.request.path, '/deliveries');
    expect(server.request.headers['Idempotency-Key'], 'the-key');
    expect(server.request.data, {
      'borrowingId': 'b',
      'type': 'OUTBOUND',
      'borrowerAddress': 'El Menzah, Rabat',
      'proposedPrice': '15.00',
    });
    expect(delivery.bookTitle, 'Atomic Habits');
    expect(delivery.price, Money.parse('15.00'));
    expect(delivery.status, DeliveryStatus.assigned);
    expect(delivery.payerName, 'Salma Bennani');
    expect(delivery.pickupAddress, 'Agdal, Rabat');
    expect(delivery.driverName, isNull);
    expect(delivery.createdAt.isUtc, isFalse);
    expect(delivery.pickedUpAt, isNull);
    expect(changes(), (1, 1));
  });

  test('organizes a return with its type', () async {
    server.status = 201;
    await organize(type: DeliveryType.returning);
    expect((server.request.data as Map)['type'], 'RETURN');
  });

  test('cancels, and announces it even without an answer', () async {
    await deliveries().cancel('abc');
    expect(server.request.method, 'PATCH');
    expect(server.request.path, '/deliveries/abc/cancel');
    expect(changes(), (1, 1));

    refuseWith(503, 'SERVICE_UNAVAILABLE');
    await expectLater(deliveries().cancel('abc'), throwsA(isA<AppException>()));
    // A retry gives the same answer, so the delivery does not change.
    expect(changes(), (1, 2));
  });

  test('a request without answer may have created the delivery', () async {
    refuseWith(503, 'SERVICE_UNAVAILABLE');
    await expectLater(organize(), throwsA(isA<AppException>()));
    expect(changes(), (1, 1));
  });

  test('reads a mission, or its summary', () async {
    expect(await deliveries().getMission('abc'), isA<Delivery>());
    expect(server.request.path, '/deliveries/abc');

    server.answer = _summary;
    final summary = await deliveries().getMission('abc') as MissionSummary;
    expect(summary.type, DeliveryType.outbound);
    expect(summary.price, Money.parse('15.00'));
    expect(summary.pickupCity, 'Fès');
    expect(summary.destinationCity, isNull);
  });

  test('asks for the missions that the driver transports', () async {
    server.answer = {
      'content': [_summary],
      'page': 0,
      'size': 100,
      'totalElements': 1,
    };
    expect(await deliveries().getOngoing(), hasLength(1));
    expect(
      server.request.uri.query,
      'scope=driver&status=ASSIGNED&status=PICKED_UP&status=IN_TRANSIT'
      '&status=DELIVERED&page=0&size=100',
    );
  });

  test('a refused mission is hidden until another login', () async {
    final page = {
      'content': [
        _summary,
        {..._summary, 'id': 'other'},
      ],
      'page': 0,
      'size': 20,
      'totalElements': 2,
    };
    Future<List<String>> ids() async {
      server
        ..status = 200
        ..answer = page;
      return [
        for (final mission in (await deliveries().getAvailable(page: 0)).items)
          mission.id,
      ];
    }

    expect(await ids(), [_summary['id'], 'other']);
    expect(server.request.path, '/deliveries/available');

    await deliveries().refuse('other');
    expect(server.request.path, '/deliveries/other/refuse');
    expect(server.request.method, 'POST');
    expect(await ids(), [_summary['id']]);
    expect(changes(), (1, 0));

    await container.read(sessionRepositoryProvider.notifier).end();
    expect(await ids(), hasLength(2));
  });

  test('a refusal that fails hides nothing', () async {
    refuseWith(409, 'DRIVER_UNAVAILABLE');
    await expectLater(deliveries().refuse('x'), throwsA(isA<AppException>()));
    server
      ..status = 200
      ..answer = {
        'content': [
          {..._summary, 'id': 'x'},
        ],
        'totalElements': 1,
      };
    expect((await deliveries().getAvailable(page: 0)).items, hasLength(1));
  });

  test('accepts', () async {
    expect((await deliveries().accept('abc')).senderName, 'Youssef Amrani');
    expect(server.request.method, 'PATCH');
    expect(server.request.path, '/deliveries/abc/accept');
    expect(changes(), (1, 0));
  });

  test('only a refusal that shows an old screen announces a change', () async {
    refuseWith(409, 'DELIVERY_ALREADY_ASSIGNED');
    await expectLater(deliveries().accept('a'), throwsA(isA<AppException>()));
    expect(changes(), (1, 0));

    refuseWith(403, 'ACCOUNT_INACTIVE');
    await expectLater(deliveries().accept('a'), throwsA(isA<AppException>()));
    expect(changes(), (1, 0));
  });

  test('sends each step of the transport', () async {
    for (final (send, method, path, body) in [
      (
        () => deliveries().verifyCode('a', CodeOperation.pickup, '012345'),
        'POST',
        'verify-pickup',
        {'code': '012345'},
      ),
      (() => deliveries().start('a'), 'PATCH', 'start', null),
      (
        () => deliveries().verifyCode('a', CodeOperation.delivery, '012345'),
        'POST',
        'verify-delivery',
        {'code': '012345'},
      ),
      (() => deliveries().pay('a'), 'POST', 'payment', null),
      (
        () => deliveries().fail('a', ' Personne. '),
        'POST',
        'failure',
        {'reason': 'Personne.'},
      ),
    ]) {
      final before = changes().$1;
      expect((await send()).senderName, 'Youssef Amrani');
      expect(server.request.method, method);
      expect(server.request.path, '/deliveries/a/$path');
      expect(server.request.data, body);
      expect(changes().$1, before + 1, reason: path);
    }
  });

  test('a wrong code changes nothing, a step already done does', () async {
    refuseWith(400, 'INVALID_CODE');
    Future<void> verify() => expectLater(
      deliveries().verifyCode('a', CodeOperation.pickup, '000000'),
      throwsA(isA<AppException>()),
    );
    await verify();
    expect(changes(), (0, 0));
    refuseWith(409, 'CODE_ALREADY_USED');
    await verify();
    expect(changes(), (1, 0));
  });

  test('reads the reason of a failure', () async {
    server.answer = {
      ..._delivery,
      'status': 'FAILED',
      'failureReason': 'Adresse fermée.',
    };
    final delivery = await deliveries().getMission('a') as Delivery;
    expect(delivery.status, DeliveryStatus.failed);
    expect(delivery.failureReason, 'Adresse fermée.');
  });

  test('asks for the missions that ended', () async {
    server.answer = {
      'content': [_summary],
      'totalElements': 1,
    };
    expect((await deliveries().getPast(page: 2)).items, hasLength(1));
    expect(
      server.request.uri.query,
      'scope=driver&status=COMPLETED&status=FAILED&page=2&size=20',
    );
  });

  test('reads a code', () async {
    server.answer = {'operation': 'PICKUP', 'code': '012345'};
    expect(await deliveries().getCode('abc', CodeOperation.pickup), '012345');
    expect(server.request.uri.path, endsWith('/deliveries/abc/code'));
    expect(server.request.uri.query, 'operation=PICKUP');
    expect(changes(), (0, 0));

    refuseWith(409, 'CODE_ALREADY_USED');
    await expectLater(
      deliveries().getCode('abc', CodeOperation.pickup),
      throwsA(isA<AppException>()),
    );
    expect(changes(), (1, 0));
  });
}
