import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/book.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_chip.dart';
import '../../../core/widgets/auto_direction_text.dart';
import '../../../core/widgets/book_cover.dart';
import '../../../core/widgets/message_block.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/catalogue_view_model.dart';
import 'book_list_page.dart';
import 'book_skeletons.dart';

/// M01 - Accueil.
class CatalogueView extends ConsumerStatefulWidget {
  const CatalogueView({super.key});

  @override
  ConsumerState<CatalogueView> createState() => _CatalogueViewState();
}

class _CatalogueViewState extends ConsumerState<CatalogueView> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _clear() {
    _query.clear();
    ref.read(catalogueFiltersProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(catalogueFiltersProvider);
    final filtersViewModel = ref.read(catalogueFiltersProvider.notifier);
    return BookListPage(
      title: 'Trouver un livre',
      header: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.inset,
            AppSpacing.icon,
            AppSpacing.inset,
            AppSpacing.list,
          ),
          child: Semantics(
            label: 'Rechercher par titre ou auteur',
            child: TextField(
              controller: _query,
              onChanged: filtersViewModel.type,
              onSubmitted: filtersViewModel.search,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              style: AppTextStyles.body,
              decoration: const InputDecoration(
                hintText: 'Titre ou auteur',
                prefixIcon: Padding(
                  padding: EdgeInsets.only(
                    left: AppSpacing.list,
                    right: AppSpacing.icon,
                  ),
                  child: Icon(
                    Icons.search_rounded,
                    color: AppColors.textPrimary,
                  ),
                ),
                prefixIconConstraints: BoxConstraints(minHeight: AppSize.touch),
              ),
            ),
          ),
        ),
        _Categories(
          selected: filters.category,
          onChanged: filtersViewModel.choose,
        ),
        const SizedBox(height: AppSpacing.inset),
      ],
      list: ref.watch(catalogueViewModelProvider),
      viewModel: ref.read(catalogueViewModelProvider.notifier),
      skeleton: const CatalogueSkeleton(),
      empty: filters.isEmpty
          ? MessageBlock(
              title: 'Aucun livre pour le moment',
              message: 'Publiez un livre que vous aimeriez prêter.',
              action: 'Ajouter un livre',
              onAction: () => context.go(AppRoutes.addBook),
            )
          : MessageBlock(
              title: 'Aucun livre trouvé',
              message: _noResult(filters),
              action: 'Effacer les filtres',
              onAction: _clear,
            ),
      // Two books per line.
      rowCount: (list) => (list.books.length + 1) ~/ 2,
      rowBuilder: (list, index) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.list,
        children: [
          for (final i in [index * 2, index * 2 + 1])
            Expanded(
              child: i < list.books.length
                  ? _BookCard(list.books[i])
                  : const SizedBox.shrink(),
            ),
        ],
      ),
    );
  }

  static String _noResult(CatalogueFilters filters) {
    final query = filters.query.isEmpty ? '' : ' pour « ${filters.query} »';
    final category = filters.category == null
        ? ''
        : ' dans ${filters.category!.label}';
    return 'Aucun résultat$query$category.';
  }
}

class _Categories extends StatelessWidget {
  const _Categories({required this.selected, required this.onChanged});

  final BookCategory? selected;
  final ValueChanged<BookCategory?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.inset),
      child: Row(
        spacing: AppSpacing.icon,
        children: [
          for (final category in [null, ...BookCategory.values])
            AppChip(
              label: category?.label ?? 'Tous',
              isSelected: category == selected,
              onTap: () => onChanged(category),
            ),
        ],
      ),
    );
  }
}

class _BookCard extends StatelessWidget {
  const _BookCard(this.book);

  final Book book;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => context.go(AppRoutes.catalogueBook(book.id)),
        borderRadius: BorderRadius.circular(AppRadius.cover),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BookCover(
              title: book.title,
              author: book.author,
              coverUrl: book.coverUrl,
            ),
            const SizedBox(height: AppSpacing.list),
            AutoDirectionText(
              book.title,
              style: AppTextStyles.body,
              maxLines: 2,
            ),
            const SizedBox(height: AppSpacing.tight),
            AutoDirectionText(
              book.author,
              style: AppTextStyles.supporting.copyWith(
                color: AppColors.textSecondary,
              ),
              maxLines: 1,
            ),
            const SizedBox(height: AppSpacing.tight),
            StatusBadge.book(book.status),
          ],
        ),
      ),
    );
  }
}
