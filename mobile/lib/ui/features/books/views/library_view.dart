import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/book.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/action_row.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/auto_direction_text.dart';
import '../../../core/widgets/book_cover.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/message_block.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/library_view_model.dart';
import 'book_list_page.dart';
import 'book_skeletons.dart';

enum _BookAction { edit, withdraw }

/// M03 - Ma bibliothèque.
class LibraryView extends ConsumerWidget {
  const LibraryView({super.key});

  Future<void> _openMenu(BuildContext context, WidgetRef ref, Book book) async {
    final action = await showAppSheet<_BookAction>(
      context,
      title: book.title,
      children: (context) => [
        ActionRow(
          icon: Icons.edit_outlined,
          label: 'Modifier',
          onTap: () => Navigator.pop(context, _BookAction.edit),
        ),
        if (book.canBeWithdrawn)
          ActionRow(
            icon: Icons.remove_circle_outline_rounded,
            label: 'Retirer du catalogue',
            isDestructive: true,
            onTap: () => Navigator.pop(context, _BookAction.withdraw),
          )
        else ...[
          const SizedBox(height: AppSpacing.inset),
          Text(
            'Un livre réservé ou emprunté ne peut pas être retiré du '
            'catalogue.',
            style: AppTextStyles.supporting.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
    if (!context.mounted) return;
    switch (action) {
      case _BookAction.edit:
        context.go(AppRoutes.editLibraryBook(book.id));
      case _BookAction.withdraw:
        await _withdraw(context, ref, book);
      case null:
    }
  }

  Future<void> _withdraw(BuildContext context, WidgetRef ref, Book book) async {
    final viewModel = ref.read(libraryViewModelProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final isConfirmed = await confirm(
      context,
      title: 'Retirer ce livre ?',
      message:
          'Les autres membres ne le verront plus. Pour le prêter de nouveau, '
          'vous devrez le publier une nouvelle fois.',
      action: 'Retirer du catalogue',
    );
    if (!isConfirmed) return;
    final error = await viewModel.withdraw(book);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BookListPage(
      title: 'Ma bibliothèque',
      list: ref.watch(libraryViewModelProvider),
      viewModel: ref.read(libraryViewModelProvider.notifier),
      skeleton: const LibrarySkeleton(),
      empty: const MessageBlock(
        title: 'Aucun livre pour le moment',
        message: 'Publiez un livre que vous aimeriez prêter.',
      ),
      rowCount: (list) => list.books.length,
      rowBuilder: (list, index) => _BookRow(
        book: list.books[index],
        onMenu: () => _openMenu(context, ref, list.books[index]),
      ),
      bottom: FilledButton(
        onPressed: () => context.go(AppRoutes.addBook),
        child: const Text('Ajouter un livre'),
      ),
    );
  }
}

class _BookRow extends StatelessWidget {
  const _BookRow({required this.book, required this.onMenu});

  final Book book;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Semantics(
            button: true,
            child: InkWell(
              onTap: () => context.go(AppRoutes.libraryBook(book.id)),
              borderRadius: BorderRadius.circular(AppRadius.cover),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.list,
                children: [
                  SizedBox(
                    width: 64,
                    child: BookCover(
                      title: book.title,
                      coverUrl: book.coverUrl,
                      size: CoverSize.small,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.tight,
                      children: [
                        AutoDirectionText(
                          book.title,
                          style: AppTextStyles.body,
                          maxLines: 2,
                        ),
                        AutoDirectionText(
                          book.author,
                          style: AppTextStyles.supporting.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                        ),
                        StatusBadge.book(book.status),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (book.canBeEdited)
          IconButton(
            onPressed: onMenu,
            tooltip: 'Actions pour ${book.title}',
            color: AppColors.textPrimary,
            icon: const Icon(Icons.more_vert_rounded),
          ),
      ],
    );
  }
}
