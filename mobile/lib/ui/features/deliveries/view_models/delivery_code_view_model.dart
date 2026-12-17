import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/delivery_repository.dart';
import '../../../../domain/models/delivery.dart';

typedef CodeKey = ({String id, CodeOperation operation});

final deliveryCodeViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<DeliveryCodeViewModel, String, CodeKey>(
      DeliveryCodeViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// M08, code of the user. It can fail while the delivery is shown.
class DeliveryCodeViewModel extends AsyncNotifier<String> {
  DeliveryCodeViewModel(this.key);

  final CodeKey key;

  @override
  Future<String> build() =>
      ref.read(deliveryRepositoryProvider).getCode(key.id, key.operation);

  void retry() => ref.invalidateSelf();
}
