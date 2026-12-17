import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/borrowing.dart';
import '../../../core/format/dates.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/action_row.dart';
import '../../../core/widgets/auto_direction_text.dart';
import '../../../core/widgets/book_cover.dart';
import '../../../core/widgets/bottom_actions.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/info_line.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/message_block.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/skeleton_block.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/borrowing_action_view_models.dart';
import '../view_models/borrowing_detail_view_model.dart';
import 'accept_borrowing_sheet.dart';

const _padding = EdgeInsets.fromLTRB(
  AppSpacing.inset,
  0,
  AppSpacing.inset,
  AppSpacing.inset,
);

const _canReport = {
  BorrowingStatus.borrowed,
  BorrowingStatus.returning,
  BorrowingStatus.completed,
};

/// M06 - Détail de l'emprunt.
class BorrowingDetailView extends ConsumerWidget {
  const BorrowingDetailView({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.read(borrowingDetailViewModelProvider(id).notifier);
    return AsyncContent(
      value: ref.watch(borrowingDetailViewModelProvider(id)),
      loading: Scaffold(appBar: AppBar(), body: const _Skeleton()),
      error: (error) => Scaffold(
        appBar: AppBar(),
        body: Padding(
          padding: const EdgeInsets.all(AppSpacing.inset),
          child:
              error is AppException && error.code == AppException.notFoundCode
              ? MessageBlock(
                  title: 'Emprunt introuvable',
                  message: "Il n'existe pas, ou il concerne d'autres membres.",
                  action: 'Voir mes emprunts',
                  onAction: () => context.go(AppRoutes.activity),
                )
              : LoadError(error: error, onRetry: viewModel.refresh),
        ),
      ),
      data: (borrowing) {
        final isOwner = viewModel.isOwner(borrowing);
        return Scaffold(
          appBar: AppBar(),
          body: RefreshIndicator(
            onRefresh: viewModel.refresh,
            color: AppColors.textPrimary,
            backgroundColor: AppColors.bgApp,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: _padding,
              children: [
                _Book(borrowing),
                _NextStep(borrowing: borrowing, isOwner: isOwner),
                const SizedBox(height: AppSpacing.section),
                _Facts(borrowing: borrowing, isOwner: isOwner),
                // A driver has carried the book, so a problem can be reported.
                if (_canReport.contains(borrowing.status)) ...[
                  const SizedBox(height: AppSpacing.section),
                  ActionRow(
                    icon: Icons.flag_outlined,
                    label: 'Signaler un problème',
                    trailing: Icons.chevron_right_rounded,
                    onTap: () => context.go(
                      AppRoutes.report(AppRoutes.borrowing(borrowing.id)),
                    ),
                  ),
                ],
              ],
            ),
          ),
          bottomNavigationBar: _Actions(borrowing: borrowing, isOwner: isOwner),
        );
      },
    );
  }
}

class _Book extends StatelessWidget {
  const _Book(this.borrowing);

  final Borrowing borrowing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () =>
            context.go(AppRoutes.borrowedBook(borrowing.id, borrowing.bookId)),
        borderRadius: BorderRadius.circular(AppRadius.cover),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.list,
          children: [
            SizedBox(
              width: 96,
              child: BookCover(
                title: borrowing.bookTitle,
                coverUrl: borrowing.bookCoverUrl,
                size: CoverSize.small,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AutoDirectionText(
                    borrowing.bookTitle,
                    style: AppTextStyles.title,
                  ),
                  const SizedBox(height: AppSpacing.tight),
                  AutoDirectionText(
                    borrowing.bookAuthor,
                    style: AppTextStyles.supporting.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.list),
                  StatusBadge.borrowing(borrowing.status),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What happened, or what happens next and who must act.
class _NextStep extends StatelessWidget {
  const _NextStep({required this.borrowing, required this.isOwner});

  final Borrowing borrowing;
  final bool isOwner;

  (String? title, String message)? get _content {
    final Borrowing(:borrowerName, :ownerName) = borrowing;
    return switch (borrowing.status) {
      BorrowingStatus.pending when borrowing.canBeAccepted =>
        isOwner
            ? (
                'À vous de répondre',
                'Si vous acceptez, le livre sera réservé pour $borrowerName.',
              )
            : ('$ownerName doit répondre', "Sa réponse s'affichera ici."),
      BorrowingStatus.pending =>
        isOwner
            ? (
                'Livre déjà réservé',
                'Vous avez accepté une autre demande. Vous pourrez accepter '
                    'celle-ci quand le livre sera de nouveau disponible.',
              )
            : (
                'Livre réservé pour un autre membre',
                'Votre demande reste en attente. Elle pourra être acceptée '
                    'quand le livre sera de nouveau disponible.',
              ),
      BorrowingStatus.accepted when borrowing.hasDelivery => (
        'La livraison est organisée',
        isOwner
            ? 'Suivez-la pour voir votre code de collecte et le livreur '
                  'affecté.'
            : 'Suivez-la pour voir votre code de livraison et sa progression.',
      ),
      BorrowingStatus.accepted =>
        isOwner
            ? (
                'Livre réservé pour $borrowerName',
                'Prochaine étape : $borrowerName organise la livraison.',
              )
            : (
                'Le livre est réservé pour vous',
                "Prochaine étape : organiser sa livraison jusqu'à vous.",
              ),
      BorrowingStatus.rejected => (
        null,
        isOwner
            ? 'Cette demande a été refusée.'
            : "Votre demande n'a pas été acceptée. D'autres livres vous "
                  'attendent dans le catalogue.',
      ),
      BorrowingStatus.cancelled => (
        null,
        'Cet emprunt a été annulé avant la livraison.',
      ),
      BorrowingStatus.completed => (
        null,
        isOwner
            ? 'Votre livre vous a été rendu. Il est de nouveau disponible dans '
                  'le catalogue.'
            : 'Vous avez rendu ce livre. Merci !',
      ),
      // Also a return whose request was cut in the middle.
      BorrowingStatus.borrowed || BorrowingStatus.returning
          when borrowing.hasReturn =>
        isOwner
            ? (
                'Votre livre revient',
                'Suivez le retour pour voir votre code de livraison. Donnez-le '
                    'au livreur quand vous recevez le livre.',
              )
            : (
                'Le retour est organisé',
                'Suivez-le pour voir votre code de collecte. Vous paierez le '
                    'livreur quand il prendra le livre.',
              ),
      BorrowingStatus.borrowed || BorrowingStatus.returning =>
        isOwner
            ? (
                'Le livre est chez $borrowerName',
                "$borrowerName organisera son retour jusqu'à vous.",
              )
            : (
                'Le livre est chez vous',
                "Quand vous l'aurez lu, organisez son retour jusqu'à "
                    '$ownerName. Vous paierez ce transport aussi.',
              ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final content = _content;
    if (content == null) return const SizedBox.shrink();
    final (title, message) = content;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.section),
      child: InfoCard(title: title, message: message),
    );
  }
}

/// The other member, and the dates.
class _Facts extends StatelessWidget {
  const _Facts({required this.borrowing, required this.isOwner});

  final Borrowing borrowing;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final dates = [
      (isOwner ? 'Demande reçue' : 'Demande envoyée', borrowing.createdAt),
      ('Demande acceptée', borrowing.acceptedAt),
      (
        isOwner ? "Livre reçu par l'emprunteur" : 'Livre reçu',
        borrowing.borrowedAt,
      ),
      ('Livre restitué', borrowing.returnedAt),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.list,
      children: [
        InfoLine(
          label: isOwner ? 'Emprunteur' : 'Propriétaire',
          value: isOwner ? borrowing.borrowerName : borrowing.ownerName,
        ),
        for (final (label, date) in dates)
          if (date != null) InfoLine(label: label, value: formatDate(date)),
      ],
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.borrowing, required this.isOwner});

  final Borrowing borrowing;
  final bool isOwner;

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final viewModel = ref.read(
      borrowingEndViewModelProvider(borrowing.id).notifier,
    );
    final isConfirmed = await confirm(
      context,
      title: 'Refuser cette demande ?',
      message: '${borrowing.borrowerName} verra votre refus dans ses emprunts.',
      action: 'Refuser la demande',
      cancel: 'Garder la demande',
    );
    if (isConfirmed && context.mounted) await viewModel.reject();
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final viewModel = ref.read(
      borrowingEndViewModelProvider(borrowing.id).notifier,
    );
    final isConfirmed = borrowing.isPending
        ? await confirm(
            context,
            title: 'Annuler cette demande ?',
            message:
                "${borrowing.ownerName} ne pourra plus l'accepter. Vous "
                'pourrez demander ce livre de nouveau.',
            action: 'Annuler la demande',
            cancel: 'Garder la demande',
          )
        : await confirm(
            context,
            title: 'Annuler cet emprunt ?',
            message:
                'Le livre ne sera plus réservé. Un autre membre pourra '
                "l'emprunter.",
            action: "Annuler l'emprunt",
            cancel: "Garder l'emprunt",
          );
    if (isConfirmed && context.mounted) await viewModel.cancel();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(borrowingEndViewModelProvider(borrowing.id));
    final isSending = status.isSending;
    Widget label(String text) => isSending
        ? const SendingLabel('Envoi en cours')
        : Text(text, textAlign: TextAlign.center);

    final actions = [
      if (isOwner && borrowing.isPending) ...[
        if (borrowing.canBeAccepted)
          FilledButton(
            onPressed: isSending
                ? null
                : () => showAcceptBorrowingSheet(context, borrowing),
            child: const Text('Accepter'),
          ),
        OutlinedButton(
          onPressed: isSending ? null : () => _reject(context, ref),
          child: label('Refuser'),
        ),
      ] else if (borrowing.isPending || borrowing.canBeReleased) ...[
        if (!isOwner && borrowing.canBeReleased)
          FilledButton(
            onPressed: isSending
                ? null
                : () => context.go(AppRoutes.organizeDelivery(borrowing.id)),
            child: const Text('Organiser la livraison'),
          ),
        TextButton(
          onPressed: isSending ? null : () => _cancel(context, ref),
          style: TextButton.styleFrom(foregroundColor: AppColors.statusError),
          child: label(
            borrowing.isPending ? 'Annuler la demande' : "Annuler l'emprunt",
          ),
        ),
      ] else if (borrowing.status == BorrowingStatus.accepted)
        FilledButton(
          onPressed: () => context.go(
            AppRoutes.delivery(borrowing.id, borrowing.outboundDeliveryId!),
          ),
          child: const Text('Suivre la livraison'),
        )
      else if (borrowing.returnDeliveryId case final returnId?) ...[
        if (borrowing.status == BorrowingStatus.completed)
          // It can still wait for its payment.
          OutlinedButton(
            onPressed: () =>
                context.go(AppRoutes.delivery(borrowing.id, returnId)),
            child: const Text('Voir le retour'),
          )
        else
          FilledButton(
            onPressed: () =>
                context.go(AppRoutes.delivery(borrowing.id, returnId)),
            child: const Text('Suivre le retour'),
          ),
      ] else if (borrowing.status == BorrowingStatus.borrowed) ...[
        if (!isOwner)
          FilledButton(
            onPressed: () => context.go(AppRoutes.organizeReturn(borrowing.id)),
            child: const Text('Organiser le retour'),
          ),
        // The delivery can still wait for its payment.
        if (borrowing.outboundDeliveryId case final outboundId?)
          OutlinedButton(
            onPressed: () =>
                context.go(AppRoutes.delivery(borrowing.id, outboundId)),
            child: const Text('Voir la livraison'),
          ),
      ] else if (!isOwner && borrowing.status == BorrowingStatus.rejected)
        OutlinedButton(
          onPressed: () => context.go(AppRoutes.home),
          child: const Text('Trouver un autre livre'),
        ),
    ];
    if (actions.isEmpty && status.message == null) {
      return const SizedBox.shrink();
    }
    return BottomActions(error: status.message, children: actions);
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: "Chargement de l'emprunt",
      child: ListView(
        padding: _padding,
        children: const [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.list,
            children: [
              SizedBox(
                width: 96,
                child: AspectRatio(aspectRatio: 2 / 3, child: SkeletonBlock()),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.list,
                  children: [
                    SkeletonBlock(width: 0.9, height: 28),
                    SkeletonBlock(width: 0.5, height: 20),
                    SkeletonBlock(width: 0.6, height: 20),
                  ],
                ),
              ),
            ],
          ),
          Card(
            margin: EdgeInsets.symmetric(vertical: AppSpacing.section),
            child: SizedBox(height: 104),
          ),
          SkeletonBlock(width: 0.6, height: 44),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(width: 0.5, height: 44),
        ],
      ),
    );
  }
}
