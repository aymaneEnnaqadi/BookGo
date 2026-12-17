import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/delivery_repository.dart';
import '../../../../data/repositories/session_repository.dart';
import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/delivery.dart';

final missionDetailViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<MissionDetailViewModel, Mission, String>(
      MissionDetailViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// L02 and L03. A [Delivery] is a mission that the driver accepted.
class MissionDetailViewModel extends AsyncNotifier<Mission> {
  MissionDetailViewModel(this.id);

  final String id;

  @override
  Future<Mission> build() async {
    final mission = await ref.read(deliveryRepositoryProvider).getMission(id);
    final userId = ref.read(sessionRepositoryProvider).userId;
    // Nobody transports their own book.
    if (mission is Delivery && mission.hasParticipant(userId)) {
      throw const AppException(
        code: AppException.notFoundCode,
        message: 'Cette mission est introuvable.',
      );
    }
    return mission;
  }

  void show(Delivery delivery) => state = AsyncData(delivery);

  /// Completes when the mission is there, or has failed.
  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } on Exception {
      // The screen shows the error of the state.
    }
  }
}
