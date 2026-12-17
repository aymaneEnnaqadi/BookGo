import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/delivery_repository.dart';
import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/delivery.dart';
import '../../../../domain/use_cases/delivery_validation.dart';
import '../../../core/forms/form_view_model.dart';
import 'mission_detail_view_model.dart';

abstract class _MissionStepViewModel extends FormViewModel {
  _MissionStepViewModel(this.id);

  /// The mission is no longer at this step. Often the previous answer was lost.
  static const _outOfDate = {
    'CODE_ALREADY_USED',
    'INVALID_DELIVERY_STATE',
    AppException.notFoundCode,
  };

  final String id;

  /// Shows the mission that the server answers.
  Future<bool> _advance(
    Future<Delivery> Function(DeliveryRepository deliveries) step, {
    Map<String, String?> errors = const {},
    String? offlineMessage,
  }) => submit(
    errors: errors,
    send: () async {
      try {
        final delivery = await step(ref.read(deliveryRepositoryProvider));
        if (ref.mounted) {
          ref.read(missionDetailViewModelProvider(id).notifier).show(delivery);
        }
      } on AppException catch (error) {
        if (_outOfDate.contains(error.code) && await _catchUp()) return;
        if (error.code != AppException.networkCode || offlineMessage == null) {
          rethrow;
        }
        throw AppException(code: error.code, message: offlineMessage);
      }
    },
  );

  /// Loads the mission again. Returns whether it shows another step.
  Future<bool> _catchUp() async {
    if (!ref.mounted) return false;
    final provider = missionDetailViewModelProvider(id);
    final old = ref.read(provider).value?.status;
    await ref.read(provider.notifier).refresh();
    return ref.mounted && ref.read(provider).value?.status != old;
  }
}

final missionStepViewModelProvider = NotifierProvider.autoDispose
    .family<MissionStepViewModel, FormStatus, String>(MissionStepViewModel.new);

/// L03, the button of the current step.
class MissionStepViewModel extends _MissionStepViewModel {
  MissionStepViewModel(super.id);

  /// Name of the field in the API.
  static const code = 'code';

  static const _wrongCode = 'INVALID_CODE';

  /// Nothing unblocks the code: the driver can only declare a failure.
  static const blockedCode = 'CODE_ATTEMPTS_EXCEEDED';

  /// [value] can have spaces between its digits.
  Future<bool> verify(CodeOperation operation, String value) {
    final digits = value.replaceAll(RegExp(r'\s'), '');
    return _advance(
      (deliveries) async {
        try {
          return await deliveries.verifyCode(id, operation, digits);
        } on AppException catch (error) {
          if (error.code != _wrongCode) rethrow;
          // Under the field, with the attempts left.
          throw AppException(
            code: error.code,
            message: error.message,
            fieldErrors: {code: error.message},
          );
        }
      },
      errors: {code: validateCode(digits)},
      offlineMessage: 'Connexion impossible. Gardez le code et réessayez.',
    );
  }

  Future<bool> start() => _advance((deliveries) => deliveries.start(id));

  Future<bool> pay() => _advance(
    (deliveries) => deliveries.pay(id),
    offlineMessage:
        'Connexion impossible. Réessayez sans risque : un seul paiement sera '
        'enregistré.',
  );
}

final missionFailureViewModelProvider = NotifierProvider.autoDispose
    .family<MissionFailureViewModel, FormStatus, String>(
      MissionFailureViewModel.new,
    );

/// L03, panel where the driver says why the mission stops.
class MissionFailureViewModel extends _MissionStepViewModel {
  MissionFailureViewModel(super.id);

  /// Name of the field in the API.
  static const reason = 'reason';

  Future<bool> fail(String value) => _advance(
    (deliveries) => deliveries.fail(id, value),
    errors: {reason: validateFailureReason(value)},
  );
}
