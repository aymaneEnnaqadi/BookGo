import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/delivery_repository.dart';
import '../../../../domain/models/delivery.dart';
import '../../../../domain/models/result_page.dart';
import '../../../core/lists/paged_list_view_model.dart';

final missionHistoryViewModelProvider =
    AsyncNotifierProvider.autoDispose<
      MissionHistoryViewModel,
      PagedList<MissionSummary>
    >(
      MissionHistoryViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// L04. Only the driver ends their own missions.
class MissionHistoryViewModel extends PagedListViewModel<MissionSummary> {
  @override
  String idOf(MissionSummary item) => item.id;

  @override
  get changes => [deliveryChangesProvider];

  @override
  Future<ResultPage<MissionSummary>> fetch(int page) =>
      ref.read(deliveryRepositoryProvider).getPast(page: page);
}
