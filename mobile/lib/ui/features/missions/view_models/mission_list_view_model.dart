import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;

import '../../../../data/repositories/delivery_repository.dart';
import '../../../../domain/models/delivery.dart';
import '../../../../domain/models/result_page.dart';
import '../../../core/lists/paged_list_view_model.dart';
import 'driver_home_view_model.dart';

final missionListViewModelProvider =
    AsyncNotifierProvider.autoDispose<
      MissionListViewModel,
      PagedList<MissionSummary>
    >(
      MissionListViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// L01, missions that the driver can accept. Empty while they are unavailable.
class MissionListViewModel extends PagedListViewModel<MissionSummary> {
  @override
  String idOf(MissionSummary item) => item.id;

  @override
  get changes => [deliveryChangesProvider];

  /// The other drivers take missions in the meantime.
  @override
  bool get reloadsOnReturn => true;

  @override
  Future<PagedList<MissionSummary>> load() async {
    final bool isAvailable;
    try {
      isAvailable = await ref.watch(
        driverHomeViewModelProvider.selectAsync((home) => home.isAvailable),
      );
    } on ProviderException catch (error) {
      // The screen needs the reason itself, to explain it.
      Error.throwWithStackTrace(error.exception, error.stackTrace);
    }
    return isAvailable
        ? super.load()
        : const PagedList(items: [], nextPage: null);
  }

  @override
  Future<ResultPage<MissionSummary>> fetch(int page) =>
      ref.read(deliveryRepositoryProvider).getAvailable(page: page);

  @override
  void reload() {
    ref.invalidate(driverHomeViewModelProvider);
    super.reload();
  }
}
