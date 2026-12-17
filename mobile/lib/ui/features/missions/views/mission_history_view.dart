import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/delivery.dart';
import '../../../core/lists/paged_list_page.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/message_block.dart';
import '../../../core/widgets/skeleton_block.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/mission_history_view_model.dart';
import 'mission_cities.dart';

/// L04 - Historique.
class MissionHistoryView extends ConsumerWidget {
  const MissionHistoryView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PagedListPage(
      title: 'Historique',
      list: ref.watch(missionHistoryViewModelProvider),
      viewModel: ref.read(missionHistoryViewModelProvider.notifier),
      skeleton: const _Skeleton(),
      empty: const MessageBlock(
        title: 'Aucune mission terminée',
        message: "Vos missions passées s'afficheront ici.",
      ),
      rowCount: (list) => list.items.length,
      rowBuilder: (list, index) => _PastMission(list.items[index]),
    );
  }
}

class _PastMission extends StatelessWidget {
  const _PastMission(this.mission);

  final MissionSummary mission;

  @override
  Widget build(BuildContext context) {
    final MissionSummary(:type, :price) = mission;
    final hasCities = MissionCities.isKnown(mission);
    return Semantics(
      container: true,
      button: true,
      child: InkWell(
        onTap: () => context.go(AppRoutes.pastMission(mission.id)),
        child: Row(
          spacing: AppSpacing.list,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.tight,
                children: [
                  if (hasCities)
                    MissionCities(mission, style: AppTextStyles.title)
                  else
                    Text(type.label, style: AppTextStyles.title),
                  Text(
                    hasCities ? '${type.label}, ${price.label}' : price.label,
                    style: AppTextStyles.supporting.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  StatusBadge.delivery(mission.status),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textPrimary,
            ),
          ],
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: "Chargement de l'historique",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.section,
        children: [
          for (final width in const [0.6, 0.8, 0.55])
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.list,
              children: [
                SkeletonBlock(width: width, height: 28),
                const SkeletonBlock(width: 0.45, height: 20),
                const SkeletonBlock(width: 0.4, height: 20),
              ],
            ),
        ],
      ),
    );
  }
}
