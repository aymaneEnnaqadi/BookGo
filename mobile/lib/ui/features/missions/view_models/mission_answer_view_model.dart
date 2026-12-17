import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/delivery_repository.dart';
import '../../../../domain/models/app_exception.dart';
import '../../../core/forms/form_view_model.dart';
import 'mission_detail_view_model.dart';
import 'mission_list_view_model.dart';

final missionAnswerViewModelProvider = NotifierProvider.autoDispose
    .family<MissionAnswerViewModel, FormStatus, String>(
      MissionAnswerViewModel.new,
    );

/// L02, answer of the driver.
class MissionAnswerViewModel extends FormViewModel {
  MissionAnswerViewModel(this.id);

  static const alreadyAssigned = 'DELIVERY_ALREADY_ASSIGNED';
  static const driverUnavailable = 'DRIVER_UNAVAILABLE';

  /// Nobody can accept the mission any more.
  static const goneCodes = {
    alreadyAssigned,
    'INVALID_DELIVERY_STATE',
    AppException.notFoundCode,
  };

  final String id;

  Future<bool> accept() => submit(
    errors: const {},
    send: () async {
      try {
        final delivery = await _answer((deliveries) => deliveries.accept(id));
        if (ref.mounted) {
          ref.read(missionDetailViewModelProvider(id).notifier).show(delivery);
        }
      } on AppException catch (error) {
        if (error.code != AppException.networkCode) rethrow;
        throw const AppException(
          code: AppException.networkCode,
          message:
              "Connexion impossible. La mission n'est pas encore à vous. "
              'Réessayez.',
        );
      }
    },
  );

  Future<bool> refuse() => submit(
    errors: const {},
    send: () => _answer((deliveries) => deliveries.refuse(id)),
  );

  /// When the mission leaves the list of L01, behind, it must not appear there
  /// again for a moment.
  Future<T> _answer<T>(
    Future<T> Function(DeliveryRepository deliveries) send,
  ) async {
    Future<void> reloadList() =>
        thenReload(() async {}, screen: missionListViewModelProvider.future);
    final T result;
    try {
      result = await send(ref.read(deliveryRepositoryProvider));
    } on AppException catch (error) {
      if (goneCodes.contains(error.code)) await reloadList();
      rethrow;
    }
    await reloadList();
    return result;
  }
}
