import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/borrowing_repository.dart';
import '../../../../domain/use_cases/borrowing_validation.dart';
import '../../../core/forms/form_view_model.dart';
import 'borrowing_detail_view_model.dart';

abstract class _BorrowingActionViewModel extends FormViewModel {
  _BorrowingActionViewModel(this.id);

  final String id;

  Future<bool> _send(
    Future<void> Function(BorrowingRepository borrowings) action, {
    Map<String, String?> errors = const {},
  }) => submit(
    errors: errors,
    send: () => thenReload(
      () => action(ref.read(borrowingRepositoryProvider)),
      screen: borrowingDetailViewModelProvider(id).future,
    ),
  );
}

final borrowingEndViewModelProvider = NotifierProvider.autoDispose
    .family<BorrowingEndViewModel, FormStatus, String>(
      BorrowingEndViewModel.new,
    );

/// M06, refusal and cancellation.
class BorrowingEndViewModel extends _BorrowingActionViewModel {
  BorrowingEndViewModel(super.id);

  Future<bool> reject() => _send((borrowings) => borrowings.reject(id));

  Future<bool> cancel() => _send((borrowings) => borrowings.cancel(id));
}

final acceptBorrowingViewModelProvider = NotifierProvider.autoDispose
    .family<AcceptBorrowingViewModel, FormStatus, String>(
      AcceptBorrowingViewModel.new,
    );

/// M06, panel where the owner writes the pickup address.
class AcceptBorrowingViewModel extends _BorrowingActionViewModel {
  AcceptBorrowingViewModel(super.id);

  /// Name of the field in the API.
  static const address = 'ownerPickupAddress';

  Future<bool> accept(String pickupAddress) => _send(
    (borrowings) => borrowings.accept(id, pickupAddress: pickupAddress),
    errors: {address: validatePickupAddress(pickupAddress)},
  );
}
