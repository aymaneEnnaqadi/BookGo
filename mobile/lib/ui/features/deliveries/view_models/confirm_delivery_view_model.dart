import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/delivery_repository.dart';
import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/delivery.dart';
import '../../../../domain/use_cases/borrowing_validation.dart';
import '../../../core/forms/form_view_model.dart';
import '../../borrowings/view_models/borrowing_detail_view_model.dart';
import 'delivery_request_view_model.dart';

final confirmDeliveryViewModelProvider = NotifierProvider.autoDispose
    .family<ConfirmDeliveryViewModel, FormStatus, DeliveryRequestKey>(
      ConfirmDeliveryViewModel.new,
    );

/// M07, sending of the request.
class ConfirmDeliveryViewModel extends FormViewModel {
  ConfirmDeliveryViewModel(this.request);

  /// Name of the field in the API.
  static const address = 'borrowerAddress';

  static const _priceBelowMinimum = 'PRICE_BELOW_MINIMUM';

  /// The borrowing cannot have this delivery any more.
  static const changedCodes = {
    'DELIVERY_ALREADY_EXISTS',
    'INVALID_BORROWING_STATE',
    AppException.notFoundCode,
  };

  final DeliveryRequestKey request;

  String get borrowingId => request.borrowingId;

  /// Null when the delivery is not organized.
  Future<Delivery?> confirm(String borrowerAddress) async {
    Delivery? delivery;
    await submit(
      errors: {address: validateBorrowerAddress(borrowerAddress)},
      send: () async {
        delivery = await _organize(borrowerAddress);
        // M06, behind, must not show its old button again.
        await thenReload(
          () async {},
          screen: borrowingDetailViewModelProvider(borrowingId).future,
        );
      },
    );
    return delivery;
  }

  Future<Delivery> _organize(String borrowerAddress) async {
    final provider = deliveryRequestViewModelProvider(this.request);
    final request = ref.read(provider.notifier);
    try {
      return await ref
          .read(deliveryRepositoryProvider)
          .organize(
            key: request.key,
            borrowingId: borrowingId,
            type: this.request.type,
            address: borrowerAddress,
            price: ref.read(provider).requireValue.total,
          );
    } on AppException catch (error) {
      if (error.code == AppException.networkCode) {
        throw const AppException(
          code: AppException.networkCode,
          message:
              'Connexion impossible. Réessayez sans risque : une seule '
              'livraison sera créée.',
        );
      }
      if (error.code == _priceBelowMinimum && ref.mounted) {
        final minimum = await request.refreshMinimum();
        throw AppException(
          code: _priceBelowMinimum,
          message:
              'Le prix minimum vient de passer à ${minimum.label}. Vérifiez '
              'le nouveau total avant de confirmer.',
        );
      }
      rethrow;
    }
  }
}
