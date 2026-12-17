import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/delivery.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/bottom_actions.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/info_line.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/message_block.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/route_stops.dart';
import '../../../core/widgets/skeleton_block.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/mission_answer_view_model.dart';
import '../view_models/mission_detail_view_model.dart';

const _padding = EdgeInsets.fromLTRB(
  AppSpacing.inset,
  0,
  AppSpacing.inset,
  AppSpacing.inset,
);

void _goToMissions(BuildContext context) => context.go(AppRoutes.missions);

/// L02 - Détail de la mission. L03 will replace the accepted one, in
/// milestone 7.
class MissionDetailView extends ConsumerWidget {
  const MissionDetailView({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = missionDetailViewModelProvider(id);
    return AsyncContent(
      value: ref.watch(provider),
      loading: Scaffold(appBar: AppBar(), body: const _Skeleton()),
      error: (error) => Scaffold(
        appBar: AppBar(),
        body: Padding(
          padding: const EdgeInsets.all(AppSpacing.inset),
          child:
              error is AppException && error.code == AppException.notFoundCode
              ? MessageBlock(
                  title: 'Mission indisponible',
                  message: 'Elle a été prise par un autre livreur, ou annulée.',
                  action: 'Voir les missions',
                  onAction: () => _goToMissions(context),
                )
              : LoadError(
                  error: error,
                  onRetry: ref.read(provider.notifier).refresh,
                ),
        ),
      ),
      data: (mission) => switch (mission) {
        MissionSummary() => _Offer(mission),
        Delivery() => _Accepted(mission),
      },
    );
  }
}

/// A mission to accept or to refuse.
class _Offer extends ConsumerStatefulWidget {
  const _Offer(this.mission);

  final MissionSummary mission;

  @override
  ConsumerState<_Offer> createState() => _OfferState();
}

class _OfferState extends ConsumerState<_Offer> {
  late final _provider = missionAnswerViewModelProvider(widget.mission.id);

  /// The button that shows the sending.
  bool _isRefusing = false;

  Future<void> _accept() async {
    setState(() => _isRefusing = false);
    final isAccepted = await ref.read(_provider.notifier).accept();
    if (!isAccepted) await _leaveIfGone();
  }

  Future<void> _refuse() async {
    setState(() => _isRefusing = true);
    final isRefused = await ref.read(_provider.notifier).refuse();
    if (!isRefused) return _leaveIfGone();
    if (mounted) _goToMissions(context);
  }

  Future<void> _leaveIfGone() async {
    if (!mounted) return;
    final code = ref.read(_provider).errorCode;
    if (!MissionAnswerViewModel.goneCodes.contains(code)) return;
    final isTaken = code == MissionAnswerViewModel.alreadyAssigned;
    await showNotice(
      context,
      title: isTaken ? 'Mission déjà prise' : 'Mission indisponible',
      message: isTaken
          ? "Un autre livreur l'a acceptée avant vous. Choisissez-en une "
                'autre.'
          : 'Elle a été prise par un autre livreur, ou annulée.',
      action: 'Voir les missions',
    );
    if (mounted) _goToMissions(context);
  }

  @override
  Widget build(BuildContext context) {
    final mission = widget.mission;
    final status = ref.watch(_provider);
    final MissionSummary(:pickupCity, :destinationCity) = mission;
    return Scaffold(
      appBar: AppBar(),
      body: SingleChildScrollView(
        padding: _padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.section,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.tight,
              children: [
                Text(mission.type.label, style: AppTextStyles.label),
                Semantics(
                  container: true,
                  header: true,
                  child: Text(
                    mission.price.label,
                    style: AppTextStyles.headline,
                  ),
                ),
                Text(
                  'À encaisser en espèces à la remise',
                  style: AppTextStyles.supporting.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            if (pickupCity != null || destinationCity != null)
              RouteStops(
                from: _city('Collecte', pickupCity),
                to: _city('Remise', destinationCity),
              ),
            const InfoCard(
              title: 'Adresses masquées',
              message:
                  "Les adresses précises, les noms et le livre s'affichent "
                  'dès que vous acceptez.',
            ),
          ],
        ),
      ),
      bottomNavigationBar:
          status.errorCode == MissionAnswerViewModel.driverUnavailable
          ? BottomActions(
              error:
                  'Vous êtes indisponible. Passez disponible pour accepter '
                  'une mission.',
              children: [_missionsButton(context)],
            )
          : BottomActions(
              error: MissionAnswerViewModel.goneCodes.contains(status.errorCode)
                  ? null
                  : status.message,
              children: [
                PrimaryButton(
                  label: 'Accepter la mission',
                  sendingLabel: 'Envoi en cours',
                  isSending: status.isSending && !_isRefusing,
                  onPressed: status.isSending ? null : _accept,
                ),
                OutlinedButton(
                  onPressed: status.isSending ? null : _refuse,
                  child: status.isSending && _isRefusing
                      ? const SendingLabel('Envoi en cours')
                      : const Text('Refuser'),
                ),
              ],
            ),
    );
  }

  static Widget _city(String label, String? city) => RouteStop(
    label: label,
    name: city,
    address: city == null ? 'Ville non précisée' : null,
  );
}

Widget _missionsButton(BuildContext context) => OutlinedButton(
  onPressed: () => _goToMissions(context),
  child: const Text('Voir les missions'),
);

class _Accepted extends StatelessWidget {
  const _Accepted(this.delivery);

  final Delivery delivery;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SingleChildScrollView(
        padding: _padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.section,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.list,
              children: [
                Semantics(
                  container: true,
                  header: true,
                  child: const Text(
                    'Mission acceptée',
                    style: AppTextStyles.headline,
                  ),
                ),
                StatusBadge.delivery(delivery.status),
              ],
            ),
            RouteStops(
              from: RouteStop(
                label: 'Collecte',
                name: delivery.senderName,
                address: delivery.pickupAddress,
              ),
              to: RouteStop(
                label: 'Remise',
                name: delivery.recipientName,
                address: delivery.destinationAddress,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.list,
              children: [
                InfoLine(label: 'Livre', value: delivery.bookTitle),
                InfoLine(
                  label: 'À encaisser à la remise',
                  value: delivery.price.label,
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActions(children: [_missionsButton(context)]),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chargement de la mission',
      child: ListView(
        padding: _padding,
        children: const [
          SkeletonBlock(width: 0.3, height: 20),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(width: 0.5, height: 36),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(width: 0.7, height: 20),
          SizedBox(height: AppSpacing.section),
          SkeletonBlock(width: 0.5, height: 48),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(width: 0.5, height: 48),
          Card(
            margin: EdgeInsets.symmetric(vertical: AppSpacing.section),
            child: SizedBox(height: 108),
          ),
        ],
      ),
    );
  }
}
