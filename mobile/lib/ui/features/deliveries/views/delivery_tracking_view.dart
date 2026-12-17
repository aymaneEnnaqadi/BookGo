import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/delivery.dart';
import '../../../core/format/dates.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/auto_direction_text.dart';
import '../../../core/widgets/bottom_actions.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/info_line.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/message_block.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/progress_steps.dart';
import '../../../core/widgets/route_stops.dart';
import '../../../core/widgets/skeleton_block.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/cancel_delivery_view_model.dart';
import '../view_models/delivery_tracking_view_model.dart';
import 'delivery_code_card.dart';

const _padding = EdgeInsets.fromLTRB(
  AppSpacing.inset,
  0,
  AppSpacing.inset,
  AppSpacing.inset,
);

/// M08 - Suivi de livraison, for the delivery and for the return.
class DeliveryTrackingView extends ConsumerWidget {
  const DeliveryTrackingView({
    super.key,
    required this.borrowingId,
    required this.id,
  });

  final String borrowingId;
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = deliveryTrackingViewModelProvider((
      borrowingId: borrowingId,
      id: id,
    ));
    final viewModel = ref.read(provider.notifier);
    return AsyncContent(
      value: ref.watch(provider),
      loading: Scaffold(appBar: AppBar(), body: const _Skeleton()),
      error: (error) => Scaffold(
        appBar: AppBar(),
        body: Padding(
          padding: const EdgeInsets.all(AppSpacing.inset),
          child: switch (error) {
            UnconfirmedDelivery(isBorrower: true, :final type) => MessageBlock(
              title: type == DeliveryType.returning
                  ? 'Retour à confirmer'
                  : 'Livraison à confirmer',
              message: "Votre demande n'est pas arrivée jusqu'au bout.",
              action: type == DeliveryType.returning
                  ? 'Organiser le retour'
                  : 'Organiser la livraison',
              onAction: () => context.go(
                type == DeliveryType.returning
                    ? AppRoutes.organizeReturn(borrowingId)
                    : AppRoutes.organizeDelivery(borrowingId),
              ),
            ),
            UnconfirmedDelivery(:final type) => MessageBlock(
              title: type == DeliveryType.returning
                  ? 'Retour pas encore confirmé'
                  : 'Livraison pas encore confirmée',
              message: "L'emprunteur doit confirmer sa demande de nouveau.",
              action: 'Actualiser',
              onAction: viewModel.refresh,
            ),
            AppException(code: AppException.notFoundCode) => MessageBlock(
              title: 'Livraison introuvable',
              message: "Elle n'existe pas, ou elle concerne d'autres membres.",
              action: 'Voir mes emprunts',
              onAction: () => context.go(AppRoutes.activity),
            ),
            _ => LoadError(error: error, onRetry: viewModel.refresh),
          },
        ),
      ),
      data: (delivery) {
        final userId = viewModel.userId;
        return Scaffold(
          appBar: AppBar(),
          body: RefreshIndicator(
            onRefresh: viewModel.refresh,
            color: AppColors.textPrimary,
            backgroundColor: AppColors.bgApp,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: _padding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.section,
                children: [
                  _Header(delivery, isSender: delivery.senderId == userId),
                  _Now(delivery, userId: userId),
                  _Section(
                    title: 'Progression',
                    child: ProgressSteps(_steps(delivery)),
                  ),
                  _Section(
                    title: 'Trajet',
                    child: _Route(delivery, userId: userId),
                  ),
                  _Facts(delivery, isPayer: delivery.payerId == userId),
                ],
              ),
            ),
          ),
          bottomNavigationBar: _Actions(
            delivery,
            deliveryKey: (borrowingId: borrowingId, id: id),
            isPayer: delivery.payerId == userId,
          ),
        );
      },
    );
  }
}

List<ProgressStep> _steps(Delivery delivery) {
  final status = delivery.status;
  final isEnded =
      status == DeliveryStatus.cancelled || status == DeliveryStatus.failed;
  final steps = [
    (DeliveryStatus.assigned, delivery.assignedAt),
    (DeliveryStatus.pickedUp, delivery.pickedUpAt),
    (DeliveryStatus.inTransit, null),
    (DeliveryStatus.delivered, delivery.deliveredAt),
    (DeliveryStatus.completed, delivery.completedAt),
  ];
  return [
    (
      label: delivery.isReturn ? 'Retour demandé' : 'Livraison demandée',
      time: formatDayAndTime(delivery.createdAt),
      state: StepProgress.done,
    ),
    if (status == DeliveryStatus.pending)
      (label: status.label, time: null, state: StepProgress.now),
    for (final (step, date) in steps)
      // A delivery that stopped has no next step, and a pending one already
      // says that it has no driver.
      if (isEnded
          ? date != null
          : status != DeliveryStatus.pending || step != DeliveryStatus.assigned)
        (
          label: step.label,
          time: date == null ? null : formatDayAndTime(date),
          state: isEnded || step.index < status.index
              ? StepProgress.done
              : step != status
              ? StepProgress.next
              : status == DeliveryStatus.completed
              ? StepProgress.done
              : StepProgress.now,
        ),
  ];
}

class _Header extends StatelessWidget {
  const _Header(this.delivery, {required this.isSender});

  final Delivery delivery;
  final bool isSender;

  @override
  Widget build(BuildContext context) {
    final Delivery(:type, :senderName, :recipientName) = delivery;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: AutoDirectionText(
            delivery.bookTitle,
            style: AppTextStyles.title,
          ),
        ),
        const SizedBox(height: AppSpacing.tight),
        Text(
          isSender
              ? '${type.label} vers $recipientName'
              : '${type.label} depuis $senderName',
          style: AppTextStyles.supporting.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.list),
        StatusBadge.delivery(delivery.status),
      ],
    );
  }
}

/// The code of the member, or what happens now.
class _Now extends StatelessWidget {
  const _Now(this.delivery, {required this.userId});

  final Delivery delivery;
  final String? userId;

  @override
  Widget build(BuildContext context) {
    final operation = delivery.codeFor(userId);
    final isSender = delivery.senderId == userId;
    final isPayer = delivery.payerId == userId;
    final Delivery(:recipientName, :driverName, :payerName, :isReturn) =
        delivery;
    final price = delivery.price.label;
    if (operation != null) {
      final code = DeliveryCodeCard((id: delivery.id, operation: operation));
      // On a return, the borrower pays when the book leaves.
      if (!isReturn || !isPayer) return code;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.section,
        children: [
          code,
          InfoCard(
            title: 'Préparez $price',
            message: 'En espèces. Vous les donnez au livreur avec le livre.',
          ),
        ],
      );
    }
    final (title, message) = switch (delivery.status) {
      DeliveryStatus.pending => (
        'Un livreur doit accepter',
        isSender
            ? "Votre code de collecte s'affichera ici ensuite. Gardez le "
                  'livre jusque-là.'
            : "Votre code de livraison s'affichera ici ensuite.",
      ),
      // The recipient still has a code.
      DeliveryStatus.assigned ||
      DeliveryStatus.pickedUp ||
      DeliveryStatus.inTransit => (
        'Vous avez remis le livre',
        isReturn
            ? '$driverName le rapporte à $recipientName.'
            : "$driverName le transporte jusqu'à $recipientName.",
      ),
      DeliveryStatus.delivered when isPayer && !isReturn => (
        'Payez $price au livreur',
        'En espèces. La mission se termine quand le livreur enregistre votre '
            'paiement.',
      ),
      DeliveryStatus.delivered => (
        isSender ? '$recipientName a reçu le livre' : 'Le livre est chez vous',
        'La mission se termine quand le livreur enregistre '
            '${isPayer ? 'votre paiement' : 'le paiement de $payerName'}.',
      ),
      DeliveryStatus.completed when isReturn && !isSender => (
        'Votre livre est de retour',
        "L'emprunt est terminé. Le livre est de nouveau disponible dans le "
            'catalogue.',
      ),
      DeliveryStatus.completed => (
        isSender ? '$recipientName a reçu le livre' : 'Le livre est chez vous',
        isPayer && !isSender
            ? 'Bonne lecture !'
            : "Vous n'avez plus rien à faire.",
      ),
      DeliveryStatus.failed => (
        isReturn ? 'Le retour a échoué' : 'La livraison a échoué',
        [
          if (delivery.failureReason case final reason?)
            'Motif du livreur : « $reason »',
          'Le livre reste indisponible.',
        ].join('\n'),
      ),
      DeliveryStatus.cancelled when isReturn => (
        'Retour annulé',
        isPayer
            ? "Vous pouvez en organiser un autre depuis l'emprunt."
            : '$payerName peut en organiser un autre.',
      ),
      DeliveryStatus.cancelled => (
        'Livraison annulée',
        isPayer
            ? "Vous pouvez en organiser une autre depuis l'emprunt."
            : '$payerName peut en organiser une autre.',
      ),
    };
    return InfoCard(title: title, message: message);
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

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
        child,
      ],
    );
  }
}

class _Route extends StatelessWidget {
  const _Route(this.delivery, {required this.userId});

  final Delivery delivery;
  final String? userId;

  @override
  Widget build(BuildContext context) {
    String at(String memberId, String name) =>
        memberId == userId ? 'chez vous' : 'chez $name';
    return RouteStops(
      from: RouteStop(
        label: 'Collecte ${at(delivery.senderId, delivery.senderName)}',
        address: delivery.pickupAddress,
      ),
      to: RouteStop(
        label: 'Remise ${at(delivery.recipientId, delivery.recipientName)}',
        address: delivery.destinationAddress,
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts(this.delivery, {required this.isPayer});

  final Delivery delivery;
  final bool isPayer;

  @override
  Widget build(BuildContext context) {
    final driver = delivery.driverName;
    final payerName = delivery.payerName;
    final isPaidAtPickup =
        delivery.isReturn &&
        delivery.status.index > DeliveryStatus.assigned.index;
    final payment = switch (delivery.status) {
      DeliveryStatus.completed => 'payés',
      DeliveryStatus.cancelled || DeliveryStatus.failed => 'non payés',
      _ when isPaidAtPickup =>
        isPayer ? 'donnés au livreur à la collecte' : 'payés par $payerName',
      _ when delivery.isReturn =>
        isPayer
            ? 'à donner en espèces au livreur avec le livre'
            : 'à payer par $payerName',
      _ => isPayer ? 'à payer en espèces au livreur' : 'à payer par $payerName',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.list,
      children: [
        if (driver != null) InfoLine(label: 'Livreur', value: driver),
        InfoLine(
          label: 'Prix du transport',
          value: '${delivery.price.label}, $payment',
        ),
      ],
    );
  }
}

/// What the user can still do about the delivery.
class _Actions extends ConsumerWidget {
  const _Actions(
    this.delivery, {
    required this.deliveryKey,
    required this.isPayer,
  });

  final Delivery delivery;
  final DeliveryKey deliveryKey;
  final bool isPayer;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final viewModel = ref.read(
      cancelDeliveryViewModelProvider(deliveryKey).notifier,
    );
    final isConfirmed = delivery.isReturn
        ? await confirm(
            context,
            title: 'Annuler ce retour ?',
            message:
                'Le livre reste chez vous. Vous pourrez organiser un autre '
                'retour.',
            action: 'Annuler le retour',
            cancel: 'Garder le retour',
          )
        : await confirm(
            context,
            title: 'Annuler cette livraison ?',
            message:
                "L'emprunt reste accepté. Vous pourrez organiser une autre "
                'livraison.',
            action: 'Annuler la livraison',
            cancel: 'Garder la livraison',
          );
    if (isConfirmed && context.mounted) await viewModel.cancel();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(cancelDeliveryViewModelProvider(deliveryKey));
    final borrowingId = deliveryKey.borrowingId;
    final action = switch (delivery.status) {
      DeliveryStatus.pending when isPayer => TextButton(
        onPressed: status.isSending ? null : () => _cancel(context, ref),
        style: TextButton.styleFrom(foregroundColor: AppColors.statusError),
        child: status.isSending
            ? const SendingLabel('Envoi en cours')
            : Text(
                delivery.isReturn
                    ? 'Annuler le retour'
                    : 'Annuler la livraison',
              ),
      ),
      DeliveryStatus.pending => null,
      DeliveryStatus.cancelled when isPayer => OutlinedButton(
        onPressed: () => context.go(AppRoutes.borrowing(borrowingId)),
        child: const Text("Voir l'emprunt"),
      ),
      DeliveryStatus.cancelled => null,
      // A driver has accepted.
      _ => OutlinedButton(
        onPressed: () => context.go(
          AppRoutes.report(AppRoutes.delivery(borrowingId, delivery.id)),
        ),
        child: const Text('Signaler un problème'),
      ),
    };
    if (action == null && status.message == null) {
      return const SizedBox.shrink();
    }
    return BottomActions(error: status.message, children: [?action]);
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chargement de la livraison',
      child: ListView(
        padding: _padding,
        children: const [
          SkeletonBlock(width: 0.75, height: 28),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(width: 0.55, height: 20),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(width: 0.45, height: 20),
          Card(
            margin: EdgeInsets.symmetric(vertical: AppSpacing.section),
            child: SizedBox(height: 148),
          ),
          SkeletonBlock(width: 0.4, height: 28),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(width: 0.6, height: 44),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(width: 0.55, height: 24),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(width: 0.5, height: 24),
        ],
      ),
    );
  }
}
