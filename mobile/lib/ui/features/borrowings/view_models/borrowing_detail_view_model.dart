import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/borrowing_repository.dart';
import '../../../../data/repositories/session_repository.dart';
import '../../../../domain/models/borrowing.dart';
import '../../../core/lists/reload_on_return.dart';

final borrowingDetailViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<BorrowingDetailViewModel, Borrowing, String>(
      BorrowingDetailViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// M06.
class BorrowingDetailViewModel extends AsyncNotifier<Borrowing> {
  BorrowingDetailViewModel(this.id);

  final String id;

  @override
  Future<Borrowing> build() {
    ref.listen(borrowingChangesProvider, (_, _) => ref.invalidateSelf());
    // The status follows the handovers, which the user sees in M08.
    return ref.reloadingOnReturn(
      () => ref.read(borrowingRepositoryProvider).getBorrowing(id),
      reload: ref.invalidateSelf,
    );
  }

  bool isOwner(Borrowing borrowing) =>
      borrowing.ownerId == ref.read(sessionRepositoryProvider).userId;

  /// Completes when the borrowing is there, or has failed.
  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } on Exception {
      // The screen shows the error of the state.
    }
  }
}
