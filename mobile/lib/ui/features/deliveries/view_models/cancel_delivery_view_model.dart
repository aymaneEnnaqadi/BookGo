import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/delivery_repository.dart';
import '../../../core/forms/form_view_model.dart';
import 'delivery_tracking_view_model.dart';

final cancelDeliveryViewModelProvider = NotifierProvider.autoDispose
    .family<CancelDeliveryViewModel, FormStatus, DeliveryKey>(
      CancelDeliveryViewModel.new,
    );

/// M08, the borrower cancels before a driver accepts.
class CancelDeliveryViewModel extends FormViewModel {
  CancelDeliveryViewModel(this.key);

  final DeliveryKey key;

  /// A driver may have accepted meanwhile: the screen then shows it, with the
  /// refusal of the server.
  Future<bool> cancel() => submit(
    errors: const {},
    send: () => thenReload(
      () => ref.read(deliveryRepositoryProvider).cancel(key.id),
      screen: deliveryTrackingViewModelProvider(key).future,
    ),
  );
}
