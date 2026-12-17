import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/app_exception.dart';
import '../../domain/models/delivery.dart';
import '../../domain/models/money.dart';
import '../../domain/models/result_page.dart';
import '../services/delivery_api.dart';
import 'borrowing_repository.dart';
import 'session_repository.dart';

final deliveryRepositoryProvider = Provider<DeliveryRepository>(
  (ref) => DeliveryRepository(
    ref.watch(deliveryApiProvider),
    refused: ref.read(_refusedMissionsProvider.notifier),
    onChanged: ref.read(deliveryChangesProvider.notifier)._add,
    onBorrowingsChanged: ref.read(borrowingChangesProvider.notifier).announce,
  ),
);

/// Changes when the user organizes, answers or transports a delivery, or learns
/// that what the screen shows is out of date. The screens that show deliveries
/// listen to it, to load them again.
final deliveryChangesProvider = NotifierProvider<DeliveryChanges, int>(
  DeliveryChanges.new,
);

class DeliveryChanges extends Notifier<int> {
  @override
  int build() => 0;

  void _add() => state++;
}

/// The server keeps a refused mission for the other drivers and does not
/// remember the refusal. Only this application hides it, until it restarts.
final _refusedMissionsProvider =
    NotifierProvider<_RefusedMissions, Set<String>>(_RefusedMissions.new);

class _RefusedMissions extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(sessionRepositoryProvider.select((session) => session.userId));
    return const {};
  }

  bool contains(String id) => state.contains(id);

  void add(String id) => state = {...state, id};
}

/// Every method throws an `AppException` on failure.
class DeliveryRepository {
  DeliveryRepository(
    this._api, {
    required this._refused,
    required this.onChanged,
    required this.onBorrowingsChanged,
  });

  /// The server refused because what the screen shows is out of date.
  static const _outOfDate = {
    'DELIVERY_ALREADY_EXISTS',
    'DELIVERY_ALREADY_ASSIGNED',
    'INVALID_BORROWING_STATE',
    'INVALID_DELIVERY_STATE',
    'CODE_ALREADY_USED',
    'DRIVER_UNAVAILABLE',
    AppException.notFoundCode,
  };

  final DeliveryApi _api;
  final _RefusedMissions _refused;
  final void Function() onChanged;
  final void Function() onBorrowingsChanged;

  /// The lowest price that a borrower can propose now.
  Future<Money> getMinimumPrice() async =>
      Money.parse(await _api.getMinimumPrice());

  /// Organizes the transport of a borrowed book, to the borrower at [address]
  /// or back from it. [address] must be valid. The same [key] never creates a
  /// second delivery: send it again when the answer is lost.
  Future<Delivery> organize({
    required String key,
    required String borrowingId,
    required DeliveryType type,
    required String address,
    required Money price,
  }) async {
    try {
      return (await _api.create(
        key: key,
        borrowingId: borrowingId,
        type: type.code,
        borrowerAddress: address.trim(),
        proposedPrice: price.toApi(),
      )).toDomain();
    } finally {
      // Also after a failure: the delivery can exist without its answer.
      onChanged();
      onBorrowingsChanged();
    }
  }

  /// Missions that the user can accept, the oldest first, without those they
  /// refused.
  Future<ResultPage<MissionSummary>> getAvailable({required int page}) async {
    final answer = (await _api.getAvailable(
      page: page,
      size: ResultPage.size,
    )).toDomain();
    return ResultPage(
      items: [
        for (final mission in answer.items)
          if (!_refused.contains(mission.id)) mission,
      ],
      total: answer.total,
    );
  }

  /// Missions that the user transports now, the newest first.
  Future<List<MissionSummary>> getOngoing() async => (await _api.search(
    scope: 'driver',
    statuses: [for (final status in DeliveryStatus.ongoing) status.code],
    page: 0,
    size: 100,
  )).toDomain().items;

  /// Missions that the user finished or stopped, the last accepted first.
  Future<ResultPage<MissionSummary>> getPast({required int page}) async =>
      (await _api.search(
        scope: 'driver',
        statuses: [for (final status in DeliveryStatus.past) status.code],
        page: page,
        size: ResultPage.size,
      )).toDomain();

  Future<Mission> getMission(String id) async =>
      (await _api.getDelivery(id)).toDomain();

  /// Takes the mission. The same driver can ask twice.
  Future<Delivery> accept(String id) =>
      _change(() async => (await _api.accept(id)).toDomain());

  /// Leaves the mission to the other drivers.
  Future<void> refuse(String id) => _change(() async {
    await _api.refuse(id);
    _refused.add(id);
  });

  /// Proves a handover with the [code] that the member showed. It must have six
  /// digits: a wrong one uses one of the five attempts.
  Future<Delivery> verifyCode(
    String id,
    CodeOperation operation,
    String code,
  ) => _change(
    () async => (await switch (operation) {
      CodeOperation.pickup => _api.verifyPickup(id, code),
      CodeOperation.delivery => _api.verifyDelivery(id, code),
    }).toDomain(),
  );

  Future<Delivery> start(String id) =>
      _change(() async => (await _api.start(id)).toDomain());

  /// Records the price of the mission. The server does it once.
  Future<Delivery> pay(String id) =>
      _change(() async => (await _api.pay(id)).toDomain());

  /// Stops the mission for good. Both members read the [reason].
  Future<Delivery> fail(String id, String reason) =>
      _change(() async => (await _api.fail(id, reason.trim())).toDomain());

  /// Releases the borrowing for another delivery. Only before a driver accepts.
  Future<Delivery> cancel(String id) async {
    try {
      return await _change(() async => (await _api.cancel(id)).toDomain());
    } finally {
      // Also after a failure: the borrowing can be released without the answer.
      onBorrowingsChanged();
    }
  }

  /// The six digits that the user gives to the driver.
  Future<String> getCode(String id, CodeOperation operation) async {
    try {
      return await _api.getCode(id, operation: operation.code);
    } on AppException catch (error) {
      if (_outOfDate.contains(error.code)) onChanged();
      rethrow;
    }
  }

  Future<T> _change<T>(Future<T> Function() call) async {
    final T result;
    try {
      result = await call();
    } on AppException catch (error) {
      if (_outOfDate.contains(error.code)) onChanged();
      rethrow;
    }
    onChanged();
    return result;
  }
}
