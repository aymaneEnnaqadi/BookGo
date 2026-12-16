import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/book.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/auto_direction_text.dart';
import '../../../core/widgets/book_cover.dart';
import '../../../core/widgets/info_line.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/message_block.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/book_detail_view_model.dart';
import 'book_skeletons.dart';

/// M02 - Détail du livre. "Demander l'emprunt" comes with milestone 4.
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
      data: (book) => _BookDetail(
        book: book,
        isMine: viewModel.isMine(book),
        editRoute: editRoute,
      ),
    );
  }
}

class _BookDetail extends StatelessWidget {
  const _BookDetail({
    required this.book,
    required this.isMine,
    required this.editRoute,
  });

  final Book book;
  final bool isMine;
  final String editRoute;

  /// Why there is no button, or null.
  String? get _explanation => switch (book.status) {
    BookStatus.available => null,
    BookStatus.unavailable => 'Vous avez retiré ce livre du catalogue.',
    _ when isMine => null,
    BookStatus.reserved =>
      'Ce livre est réservé pour un autre membre. Revenez plus tard.',
    BookStatus.borrowed =>
      'Ce livre est emprunté en ce moment. Revenez plus tard.',
  };

  @override
  Widget build(BuildContext context) {
    final explanation = _explanation;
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
      bottomNavigationBar: switch ((explanation, isMine)) {
        (final text?, _) => _Bottom(
          child: Text(
            text,
            style: AppTextStyles.body,
            textAlign: TextAlign.center,
          ),
        ),
        (_, true) => _Bottom(
          child: FilledButton(
            onPressed: () => context.go(editRoute),
            child: const Text('Modifier'),
          ),
        ),
        _ => null,
      },
    );
  }
}

class _Bottom extends StatelessWidget {
  const _Bottom({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    minimum: const EdgeInsets.only(bottom: AppSpacing.section),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.inset,
        AppSpacing.list,
        AppSpacing.inset,
        0,
      ),
      child: child,
    ),
  );
}
