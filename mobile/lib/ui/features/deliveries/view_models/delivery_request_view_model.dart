import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../data/repositories/borrowing_repository.dart';
import '../../../../data/repositories/delivery_repository.dart';
import '../../../../domain/models/borrowing.dart';
import '../../../../domain/models/delivery.dart';
import '../../../../domain/models/money.dart';

/// The borrowing to deliver, and the price that the borrower chooses.
@immutable
class DeliveryRequest {
  const DeliveryRequest({
    required this.borrowing,
    required this.minimum,
    this.supplement = Money.zero,
  });

  final Borrowing borrowing;
  final Money minimum;

  /// Added by the borrower, for the driver.
  final Money supplement;

  Money get total => minimum + supplement;

  bool get hasSupplement => supplement != Money.zero;
}

/// The borrowing, and the way of the transport.
typedef DeliveryRequestKey = ({String borrowingId, DeliveryType type});

final deliveryRequestViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<DeliveryRequestViewModel, DeliveryRequest, DeliveryRequestKey>(
      DeliveryRequestViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// M07, what the screen shows before the confirmation, for the delivery or the
/// return.
class DeliveryRequestViewModel extends AsyncNotifier<DeliveryRequest> {
  DeliveryRequestViewModel(this.request);

  static const _step = Money.oneDirham;

  final DeliveryRequestKey request;
  final _newKey = const Uuid().v4();

  String get borrowingId => request.borrowingId;

  /// Id of the future delivery. The same one is sent at each try. When an
  /// earlier request was cut in the middle, the borrowing already has it.
  String get key =>
      state.value?.borrowing.deliveryIdOf(request.type) ?? _newKey;

  @override
  Future<DeliveryRequest> build() async {
    late final Borrowing borrowing;
    late final Money minimum;
    await Future.wait([
      ref
          .read(borrowingRepositoryProvider)
          .getBorrowing(borrowingId)
          .then((value) => borrowing = value),
      ref
          .read(deliveryRepositoryProvider)
          .getMinimumPrice()
          .then((value) => minimum = value),
    ]);
    return DeliveryRequest(borrowing: borrowing, minimum: minimum);
  }

  void raise() => _changeSupplement((supplement) => supplement + _step);

  void lower() => _changeSupplement((supplement) => supplement - _step);

  void _changeSupplement(Money Function(Money supplement) change) {
    final request = state.requireValue;
    state = AsyncData(
      DeliveryRequest(
        borrowing: request.borrowing,
        minimum: request.minimum,
        supplement: change(request.supplement),
      ),
    );
  }

  /// An administrator changed the minimum. The total stays the same when it is
  /// high enough.
  Future<Money> refreshMinimum() async {
    final minimum = await ref
        .read(deliveryRepositoryProvider)
        .getMinimumPrice();
    if (ref.mounted) {
      final request = state.requireValue;
      state = AsyncData(
        DeliveryRequest(
          borrowing: request.borrowing,
          minimum: minimum,
          supplement: request.total - minimum,
        ),
      );
    }
    return minimum;
  }

  /// Completes when the request is there, or has failed.
  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } on Exception {
      // The screen shows the error of the state.
    }
  }
}
