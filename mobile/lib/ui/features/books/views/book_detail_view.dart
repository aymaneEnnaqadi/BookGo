import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/book.dart';
import '../../../../domain/models/borrowing.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/auto_direction_text.dart';
import '../../../core/widgets/book_cover.dart';
import '../../../core/widgets/bottom_actions.dart';
import '../../../core/widgets/info_line.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/message_block.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/book_detail_view_model.dart';
import '../view_models/borrow_request_view_model.dart';
import 'book_skeletons.dart';

/// M02 - Détail du livre.
class BookDetailView extends ConsumerWidget {
  const BookDetailView({super.key, required this.id, required this.editRoute});

  final String id;
  final String editRoute;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.read(bookDetailViewModelProvider(id).notifier);
    return AsyncContent(
      value: ref.watch(bookDetailViewModelProvider(id)),
      loading: Scaffold(appBar: AppBar(), body: const BookDetailSkeleton()),
      error: (error) => Scaffold(
        appBar: AppBar(),
        body: Padding(
          padding: const EdgeInsets.all(AppSpacing.inset),
          child:
              error is AppException && error.code == AppException.notFoundCode
              ? MessageBlock(
                  title: 'Livre introuvable',
                  message:
                      "Son propriétaire l'a peut-être retiré du catalogue.",
                  action: 'Voir les autres livres',
                  onAction: () => context.go(AppRoutes.home),
                )
              : LoadError(error: error, onRetry: viewModel.reload),
        ),
      ),
      data: (detail) => _BookDetail(detail: detail, editRoute: editRoute),
    );
  }
}

class _BookDetail extends StatelessWidget {
  const _BookDetail({required this.detail, required this.editRoute});

  final BookDetail detail;
  final String editRoute;

  @override
  Widget build(BuildContext context) {
    final BookDetail(:book, :isMine) = detail;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.inset,
          0,
          AppSpacing.inset,
          AppSpacing.inset,
        ),
        children: [
          Center(
            child: SizedBox(
              width: 200,
              child: BookCover(
                title: book.title,
                author: book.author,
                coverUrl: book.coverUrl,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.section),
          Semantics(
            header: true,
            child: AutoDirectionText(book.title, style: AppTextStyles.headline),
          ),
          const SizedBox(height: AppSpacing.tight),
          AutoDirectionText(
            book.author,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.list),
          StatusBadge.book(book.status),
          const SizedBox(height: AppSpacing.section),
          AutoDirectionText(book.description, style: AppTextStyles.body),
          const SizedBox(height: AppSpacing.section),
          InfoLine(
            label: 'Propriétaire',
            value: isMine ? 'Vous' : book.ownerName,
          ),
          const SizedBox(height: AppSpacing.list),
          InfoLine(label: 'État du livre', value: book.condition.label),
          const SizedBox(height: AppSpacing.list),
          InfoLine(label: 'Catégorie', value: book.category.label),
        ],
      ),
      bottomNavigationBar: _Actions(detail: detail, editRoute: editRoute),
    );
  }
}

/// What the user can do with the book, or why they can do nothing.
class _Actions extends StatelessWidget {
  const _Actions({required this.detail, required this.editRoute});

  final BookDetail detail;
  final String editRoute;

  @override
  Widget build(BuildContext context) {
    final BookDetail(:book, :isMine, :borrowing) = detail;
    if (borrowing != null) {
      return BottomActions(
        children: [
          _explanation(_ownBorrowing(book, borrowing)),
          OutlinedButton(
            onPressed: () => context.go(AppRoutes.borrowing(borrowing.id)),
            child: Text(
              borrowing.isPending ? 'Voir ma demande' : 'Voir mon emprunt',
            ),
          ),
        ],
      );
    }
    if (isMine && book.canBeEdited) {
      return BottomActions(
        children: [
          FilledButton(
            onPressed: () => context.go(editRoute),
            child: const Text('Modifier'),
          ),
        ],
      );
    }
    return switch (book.status) {
      BookStatus.available => _RequestButton(bookId: book.id),
      BookStatus.reserved => BottomActions(
        children: [
          _explanation(
            'Ce livre est réservé pour un autre membre. Revenez plus tard.',
          ),
        ],
      ),
      BookStatus.borrowed => BottomActions(
        children: [
          _explanation(
            'Ce livre est emprunté en ce moment. Revenez plus tard.',
          ),
        ],
      ),
      BookStatus.unavailable => BottomActions(
        children: [_explanation('Vous avez retiré ce livre du catalogue.')],
      ),
    };
  }

  static Widget _explanation(String text) =>
      Text(text, style: AppTextStyles.body, textAlign: TextAlign.center);

  static String _ownBorrowing(Book book, Borrowing borrowing) =>
      switch (borrowing.status) {
        BorrowingStatus.pending when book.status == BookStatus.available =>
          'Vous avez demandé ce livre. ${book.ownerName} doit répondre.',
        BorrowingStatus.pending =>
          'Ce livre est réservé pour un autre membre. Votre demande reste en '
              'attente.',
        BorrowingStatus.accepted => 'Ce livre est réservé pour vous.',
        _ => 'Vous avez ce livre en ce moment.',
      };
}

class _RequestButton extends ConsumerWidget {
  const _RequestButton({required this.bookId});

  final String bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = borrowRequestViewModelProvider(bookId);
    final status = ref.watch(provider);
    return BottomActions(
      error: status.message,
      children: [
        PrimaryButton(
          label: "Demander l'emprunt",
          sendingLabel: 'Envoi en cours',
          isSending: status.isSending,
          onPressed: () => ref.read(provider.notifier).send(),
        ),
        Text(
          'Emprunt gratuit, transport payant',
          style: AppTextStyles.supporting.copyWith(
            color: AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
