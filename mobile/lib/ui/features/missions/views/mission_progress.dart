import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/delivery.dart';
import '../../../core/format/code_formatter.dart';
import '../../../core/format/dates.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/action_row.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/bottom_actions.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/info_line.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/route_stops.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/mission_step_view_models.dart';
import 'report_failure_sheet.dart';

/// L03 - Mission en cours: only the current step, then the summary.
class MissionProgress extends ConsumerWidget {
  const MissionProgress(this.delivery, {super.key});

  final Delivery delivery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Delivery(:id, :bookTitle, :recipientName, :payerName, :isReturn) =
        delivery;
    final viewModel = ref.read(missionStepViewModelProvider(id).notifier);
    return switch (delivery.status) {
      DeliveryStatus.assigned => _Handover(
        delivery,
        key: const ValueKey(CodeOperation.pickup),
        operation: CodeOperation.pickup,
      ),
      DeliveryStatus.pickedUp => _Step(
        id: id,
        number: 2,
        title: 'Livre récupéré',
        message: 'Touchez le bouton au moment de partir.',
        action: 'Démarrer le transport',
        onAction: viewModel.start,
        children: [_Place.destination(delivery), _Rows(id)],
      ),
      DeliveryStatus.inTransit => _Handover(
        delivery,
        key: const ValueKey(CodeOperation.delivery),
        operation: CodeOperation.delivery,
      ),
      // On a return, the borrower paid at the pickup.
      DeliveryStatus.delivered => _Step(
        id: id,
        number: 4,
        title: isReturn
            ? 'Enregistrez ${delivery.price.label}'
            : 'Encaissez ${delivery.price.label}',
        message: isReturn
            ? 'Reçus de $payerName à la collecte.'
            : 'En espèces, auprès de $payerName.',
        action: 'Enregistrer le paiement',
        onAction: viewModel.pay,
        children: [
          InfoCard(
            title: 'Livre remis',
            message:
                '$bookTitle est ${isReturn ? 'de retour ' : ''}chez '
                '$recipientName. Il reste le paiement à enregistrer.',
          ),
          const _ReportRow(),
        ],
      ),
      // The two others never have a driver.
      DeliveryStatus.completed ||
      DeliveryStatus.failed ||
      DeliveryStatus.pending ||
      DeliveryStatus.cancelled => _Summary(delivery),
    };
  }
}

/// Title of the step, its content, and its only button.
class _Step extends ConsumerWidget {
  const _Step({
    required this.id,
    required this.number,
    required this.title,
    this.message,
    required this.action,
    required this.onAction,
    required this.children,
  });

  final String id;
  final int number;
  final String title;
  final String? message;
  final String action;
  final VoidCallback onAction;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final message = this.message;
    final status = ref.watch(missionStepViewModelProvider(id));
    final isBlocked = status.errorCode == MissionStepViewModel.blockedCode;
    return _Page(
      actions: BottomActions(
        error: isBlocked ? null : status.message,
        children: [
          if (isBlocked)
            OutlinedButton(
              onPressed: () => showReportFailureSheet(context, id),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.statusError,
              ),
              child: const Text('Déclarer un échec'),
            )
          else
            PrimaryButton(
              label: action,
              sendingLabel: 'Envoi en cours',
              isSending: status.isSending,
              onPressed: onAction,
            ),
        ],
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.tight,
          children: [
            Text('Étape $number sur 4', style: AppTextStyles.label),
            _Headline(title),
            if (message != null) Text(message, style: AppTextStyles.body),
          ],
        ),
        ...children,
      ],
    );
  }
}

/// The driver takes or gives the book, and types the code of the member.
class _Handover extends ConsumerStatefulWidget {
  const _Handover(this.delivery, {super.key, required this.operation});

  final Delivery delivery;
  final CodeOperation operation;

  @override
  ConsumerState<_Handover> createState() => _HandoverState();
}

class _HandoverState extends ConsumerState<_Handover> {
  final _code = TextEditingController();
  final _field = GlobalKey();

  late final _provider = missionStepViewModelProvider(widget.delivery.id);

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    FocusScope.of(context).unfocus();
    final isVerified = await ref
        .read(_provider.notifier)
        .verify(widget.operation, _code.text);
    if (isVerified) return;
    await WidgetsBinding.instance.endOfFrame;
    final field = _field.currentContext;
    // With large text, the button can hide the error.
    if (field != null && field.mounted) {
      await Scrollable.ensureVisible(
        field,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final delivery = widget.delivery;
    final isPickup = widget.operation == CodeOperation.pickup;
    final status = ref.watch(_provider);
    return _Step(
      id: delivery.id,
      number: isPickup ? 1 : 3,
      title: isPickup ? 'Récupérez le livre' : 'Remettez le livre',
      // On a return, the borrower pays when the book leaves.
      message: isPickup && delivery.isReturn
          ? 'Prenez aussi ${delivery.price.label} en espèces\u00a0: '
                '${delivery.payerName} paie ce retour.'
          : null,
      action: isPickup ? 'Valider la collecte' : 'Valider la remise',
      onAction: _verify,
      children: [
        isPickup ? _Place.pickup(delivery) : _Place.destination(delivery),
        if (status.errorCode == MissionStepViewModel.blockedCode)
          InfoCard(
            key: _field,
            title: 'Code bloqué',
            message:
                'Cinq codes incorrects ont été saisis. Cette mission ne peut '
                'plus continuer.'
                '${isPickup ? ' Laissez le livre à ${delivery.senderName}.' : ''}',
          )
        else ...[
          AppTextField(
            key: _field,
            label: isPickup ? 'Code de collecte' : 'Code de livraison',
            controller: _code,
            help: isPickup
                ? 'Demandez-le à ${delivery.senderName} quand vous prenez le '
                      'livre.'
                : 'Demandez-le à ${delivery.recipientName} quand vous donnez '
                      'le livre.',
            error: status.fieldErrors[MissionStepViewModel.code],
            onChanged: (_) => ref
                .read(_provider.notifier)
                .clearError(MissionStepViewModel.code),
            onSubmitted: _verify,
            keyboardType: TextInputType.number,
            inputFormatters: const [CodeFormatter()],
            readOnly: status.isSending,
            style: AppTextStyles.headline.copyWith(letterSpacing: 2.24),
          ),
          _Rows(delivery.id),
        ],
      ],
    );
  }
}

/// Where the driver goes now, and for which book.
class _Place extends StatelessWidget {
  _Place.pickup(Delivery delivery)
    : address = delivery.pickupAddress,
      name = delivery.senderName,
      bookTitle = delivery.bookTitle;

  _Place.destination(Delivery delivery)
    : address = delivery.destinationAddress,
      name = delivery.recipientName,
      bookTitle = delivery.bookTitle;

  final String address;
  final String name;
  final String bookTitle;

  @override
  Widget build(BuildContext context) =>
      InfoCard(title: address, message: 'Chez $name\nLivre : $bookTitle');
}

/// What the driver can do besides the step.
class _Rows extends StatelessWidget {
  const _Rows(this.id);

  final String id;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [const _ReportRow(), _FailureRow(id)],
  );
}

/// Opens M10 for this mission.
class _ReportRow extends StatelessWidget {
  const _ReportRow();

  @override
  Widget build(BuildContext context) {
    return ActionRow(
      icon: Icons.flag_outlined,
      label: 'Signaler un problème',
      trailing: Icons.chevron_right_rounded,
      onTap: () => context.go(
        AppRoutes.report(GoRouterState.of(context).matchedLocation),
      ),
    );
  }
}

class _FailureRow extends ConsumerWidget {
  const _FailureRow(this.id);

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSending = ref.watch(
      missionStepViewModelProvider(id).select((status) => status.isSending),
    );
    return ActionRow(
      icon: Icons.report_outlined,
      label: 'Déclarer un échec',
      trailing: Icons.chevron_right_rounded,
      isDestructive: true,
      onTap: isSending ? null : () => showReportFailureSheet(context, id),
    );
  }
}

/// A mission that has ended, also opened from L04.
class _Summary extends StatelessWidget {
  const _Summary(this.delivery);

  final Delivery delivery;

  @override
  Widget build(BuildContext context) {
    final Delivery(:pickedUpAt, :deliveredAt, :completedAt, :failureReason) =
        delivery;
    final price = delivery.price.label;
    final isFailed = delivery.status == DeliveryStatus.failed;
    return _Page(
      actions: BottomActions(
        children: [
          OutlinedButton(
            onPressed: () => context.go(AppRoutes.missions),
            child: const Text('Voir les missions'),
          ),
        ],
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.list,
          children: [
            _Headline(isFailed ? 'Mission arrêtée' : '$price encaissés'),
            StatusBadge.delivery(delivery.status),
          ],
        ),
        if (failureReason != null)
          InfoCard(title: 'Votre motif', message: failureReason),
        RouteStops(
          from: RouteStop(
            label: pickedUpAt == null
                ? 'Collecte non effectuée'
                : 'Collecte, ${formatDayAndTime(pickedUpAt)}',
            name: delivery.senderName,
            address: delivery.pickupAddress,
          ),
          to: RouteStop(
            label: deliveredAt == null
                ? 'Remise non effectuée'
                : 'Remise, ${formatDayAndTime(deliveredAt)}',
            name: delivery.recipientName,
            address: delivery.destinationAddress,
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.list,
          children: [
            InfoLine(label: 'Livre', value: delivery.bookTitle),
            if (isFailed)
              InfoLine(label: 'Prix non encaissé', value: price)
            else if (completedAt != null)
              InfoLine(
                label: 'Paiement enregistré',
                value: formatDayAndTime(completedAt),
              ),
          ],
        ),
        const _ReportRow(),
      ],
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.actions, required this.children});

  final Widget actions;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.inset,
          0,
          AppSpacing.inset,
          AppSpacing.inset,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.section,
          children: children,
        ),
      ),
      // Above the keyboard: some number keyboards have no button to send.
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: actions,
      ),
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    header: true,
    child: Text(text, style: AppTextStyles.headline),
  );
}
