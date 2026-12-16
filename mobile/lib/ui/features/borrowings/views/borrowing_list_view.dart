import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/borrowing.dart';
import '../../../core/lists/paged_list_page.dart';
import '../../../core/lists/paged_list_view_model.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_chip_bar.dart';
import '../../../core/widgets/book_row.dart';
import '../../../core/widgets/message_block.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/borrowing_list_view_model.dart';

/// M05 - Mes emprunts.
class BorrowingListView extends ConsumerWidget {
  const BorrowingListView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(borrowingFilterProvider);
    final viewModel = ref.read(borrowingListViewModelProvider.notifier);
    return PagedListPage(
      title: 'Mes emprunts',
      header: [
        AppChipBar(
          options: BorrowingFilter.values,
          labelOf: (filter) => filter.label,
          selected: filter,
          onChanged: ref.read(borrowingFilterProvider.notifier).choose,
        ),
        const SizedBox(height: AppSpacing.inset),
      ],
      list: ref.watch(borrowingListViewModelProvider),
      viewModel: viewModel,
      skeleton: const BookRowsSkeleton(label: 'Chargement de vos emprunts'),
      empty: switch (filter) {
        BorrowingFilter.sent => MessageBlock(
          title: 'Aucune demande envoyée',
          message: 'Trouvez un livre à emprunter.',
          action: 'Trouver un livre',
          onAction: () => context.go(AppRoutes.home),
        ),
        BorrowingFilter.received => const MessageBlock(
          title: 'Aucune demande reçue',
          message: "Les demandes pour vos livres s'afficheront ici.",
        ),
        BorrowingFilter.history => const MessageBlock(
          title: 'Aucun emprunt terminé',
          message: "Les emprunts rendus, refusés ou annulés s'afficheront ici.",
        ),
      },
      rowCount: (list) => list.items.length,
      rowBuilder: (list, index) {
        final borrowing = list.items[index];
        final row = BookRow(
          title: borrowing.bookTitle,
          coverUrl: borrowing.bookCoverUrl,
          subtitle: viewModel.isOwner(borrowing)
              ? 'Emprunteur : ${borrowing.borrowerName}'
              : 'Propriétaire : ${borrowing.ownerName}',
          subtitleLines: 2,
          status: StatusBadge.borrowing(borrowing.status),
          onTap: () => context.go(AppRoutes.borrowing(borrowing.id)),
        );
        final heading = filter == BorrowingFilter.received
            ? _heading(list, index)
            : null;
        if (heading == null) return row;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.inset,
          children: [
            Semantics(
              container: true,
              header: true,
              child: Text(heading, style: AppTextStyles.title),
            ),
            row,
          ],
        );
      },
    );
  }

  /// Title above the first request to answer, and above the first other one.
  static String? _heading(PagedList<Borrowing> list, int index) {
    final isPending = list.items[index].isPending;
    if (index > 0 && list.items[index - 1].isPending == isPending) return null;
    return isPending ? 'À vous de répondre' : 'En cours';
  }
}
