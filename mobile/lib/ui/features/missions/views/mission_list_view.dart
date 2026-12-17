import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/delivery.dart';
import '../../../core/lists/paged_list_page.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/message_block.dart';
import '../../../core/widgets/skeleton_block.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/driver_home_view_model.dart';
import '../view_models/mission_list_view_model.dart';
import 'mission_cities.dart';

/// L01 - Accueil livreur.
class MissionListView extends ConsumerWidget {
  const MissionListView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = switch (ref.watch(driverHomeViewModelProvider)) {
      AsyncData(:final value) => value,
      _ => null,
    };
    final viewModel = ref.read(missionListViewModelProvider.notifier);
    return PagedListPage(
      title: 'Missions',
      header: [if (home != null) _Header(home)],
      list: ref.watch(missionListViewModelProvider),
      viewModel: viewModel,
      skeleton: _Skeleton(hasSwitch: home == null),
      empty: home == null || home.isAvailable
          ? MessageBlock(
              title: 'Aucune mission pour le moment',
              message: "Les livraisons à faire s'afficheront ici.",
              action: 'Actualiser',
              onAction: viewModel.refresh,
            )
          : const MessageBlock(
              title: 'Vous êtes indisponible',
              message: 'Passez disponible pour voir les missions.',
            ),
      rowCount: (list) => list.items.length,
      rowGap: AppSpacing.list,
      rowBuilder: (list, index) {
        final card = _MissionCard(list.items[index]);
        if (index > 0) return card;
        return _Section(title: 'Missions proposées', children: [card]);
      },
    );
  }
}

/// The switch, then the missions to finish.
class _Header extends ConsumerWidget {
  const _Header(this.home);

  final DriverHome home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(availabilityViewModelProvider);
    final message = status.message;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.inset,
        AppSpacing.icon,
        AppSpacing.inset,
        AppSpacing.inset,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            value: home.isAvailable,
            onChanged: status.isSending
                ? null
                : (value) => ref
                      .read(availabilityViewModelProvider.notifier)
                      .change(isAvailable: value),
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Disponible',
              style: AppTextStyles.title.copyWith(color: AppColors.textPrimary),
            ),
            subtitle: Text(
              home.isAvailable
                  ? 'Vous voyez les missions proposées.'
                  : 'Aucune mission ne vous est proposée.',
              style: AppTextStyles.supporting.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.tight),
            ErrorLine(message),
          ],
          if (home.ongoing.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.section),
            _Section(
              title: 'À faire maintenant',
              children: [
                for (final mission in home.ongoing)
                  _MissionCard(mission, isOngoing: true),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.list,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text(title, style: AppTextStyles.title),
        ),
        ...children,
      ],
    );
  }
}

class _MissionCard extends StatelessWidget {
  const _MissionCard(this.mission, {this.isOngoing = false});

  final MissionSummary mission;

  /// The driver accepted it: its status says more than its type.
  final bool isOngoing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go(AppRoutes.mission(mission.id)),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.inset),
            child: Row(
              spacing: AppSpacing.list,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.tight,
                    children: [
                      Text(mission.price.label, style: AppTextStyles.title),
                      if (MissionCities.isKnown(mission))
                        MissionCities(mission, style: AppTextStyles.body),
                      if (isOngoing)
                        StatusBadge.delivery(mission.status)
                      else
                        Text(
                          mission.type.label,
                          style: AppTextStyles.supporting.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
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
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.hasSwitch});

  /// False when the real switch is already there.
  final bool hasSwitch;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chargement des missions',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.list,
        children: [
          if (hasSwitch) ...[
            const SkeletonBlock(height: 56),
            const SizedBox.shrink(),
          ],
          const SkeletonBlock(width: 0.6, height: 28),
          for (var i = 0; i < 3; i++)
            const Card(margin: EdgeInsets.zero, child: SizedBox(height: 108)),
        ],
      ),
    );
  }
}
