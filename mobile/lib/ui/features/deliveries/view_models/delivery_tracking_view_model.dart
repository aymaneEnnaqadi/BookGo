import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/borrowing_repository.dart';
import '../../../../data/repositories/delivery_repository.dart';
import '../../../../data/repositories/session_repository.dart';
import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/borrowing.dart';
import '../../../../domain/models/delivery.dart';
import 'delivery_code_view_model.dart';

/// The request was cut in the middle: the borrowing waits for a delivery that
/// does not exist. The borrower must confirm it again.
class UnconfirmedDelivery implements Exception {
  const UnconfirmedDelivery({required this.isBorrower, required this.type});

  final bool isBorrower;
  final DeliveryType type;
}

typedef DeliveryKey = ({String borrowingId, String id});

final deliveryTrackingViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<DeliveryTrackingViewModel, Delivery, DeliveryKey>(
      DeliveryTrackingViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// M08.
class DeliveryTrackingViewModel extends AsyncNotifier<Delivery> {
  DeliveryTrackingViewModel(this.key);

  static const _notFound = AppException(
    code: AppException.notFoundCode,
    message: 'Cette livraison est introuvable.',
  );

  final DeliveryKey key;

  String? get userId => ref.read(sessionRepositoryProvider).userId;

  @override
  Future<Delivery> build() async {
    ref.listen(deliveryChangesProvider, (_, _) => ref.invalidateSelf());
    try {
      final mission = await ref
          .read(deliveryRepositoryProvider)
          .getMission(key.id);
      // Another member who is also a driver receives a summary.
      if (mission is Delivery && mission.hasParticipant(userId)) return mission;
    } on AppException catch (error) {
      if (error.code != AppException.notFoundCode) rethrow;
      final borrowing = await ref
          .read(borrowingRepositoryProvider)
          .getBorrowing(key.borrowingId);
      // The moment when the borrowing reserves each delivery.
      final type = switch (borrowing.status) {
        BorrowingStatus.accepted => DeliveryType.outbound,
        BorrowingStatus.borrowed => DeliveryType.returning,
        _ => null,
      };
      if (type != null && borrowing.deliveryIdOf(type) == key.id) {
        throw UnconfirmedDelivery(
          isBorrower: borrowing.ownerId != userId,
          type: type,
        );
      }
    }
    throw _notFound;
  }

  /// Completes when the delivery is there, or has failed.
  Future<void> refresh() async {
    final operation = state.value?.codeFor(userId);
    if (operation != null) {
      ref.invalidate(
        deliveryCodeViewModelProvider((id: key.id, operation: operation)),
      );
    }
    ref.invalidateSelf();
    try {
      await future;
    } on Exception {
      // The screen shows the error of the state.
    }
  }
}
