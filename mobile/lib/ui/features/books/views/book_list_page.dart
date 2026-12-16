import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/load_error.dart';
import '../view_models/book_list_view_model.dart';

/// Common layout of M01 and M03: a title, then books that load while the user
/// scrolls.
class BookListPage extends StatelessWidget {
  const BookListPage({
    super.key,
    required this.title,
    this.header = const [],
    required this.list,
    required this.viewModel,
    required this.skeleton,
    required this.empty,
    required this.rowCount,
    required this.rowBuilder,
    this.bottom,
  });

  final String title;

  /// Between the title and the books.
  final List<Widget> header;
  final AsyncValue<BookList> list;
  final BookListViewModel viewModel;
  final Widget skeleton;
  final Widget empty;
  final int Function(BookList list) rowCount;
  final Widget Function(BookList list, int index) rowBuilder;

  /// Button above the tab bar.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final bottom = this.bottom;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: viewModel.refresh,
          color: AppColors.textPrimary,
          backgroundColor: AppColors.bgApp,
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: (notification) {
              // After an error, the user asks for the next page again.
              if (notification.metrics.axis == Axis.vertical &&
                  notification.metrics.extentAfter < 800 &&
                  list.value?.moreError == null) {
                viewModel.loadMore();
              }
              return false;
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(AppSpacing.inset),
                  sliver: SliverToBoxAdapter(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: AppTextStyles.headline),
                    ),
                  ),
                ),
                for (final widget in header) SliverToBoxAdapter(child: widget),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.inset,
                    AppSpacing.icon,
                    AppSpacing.inset,
                    AppSpacing.inset,
                  ),
                  sliver: AsyncContent(
                    value: list,
                    loading: SliverToBoxAdapter(child: skeleton),
                    error: (error) => _center(
                      LoadError(error: error, onRetry: viewModel.refresh),
                    ),
                    data: (list) => list.books.isEmpty
                        ? _center(empty)
                        : SliverList.separated(
                            itemCount: rowCount(list) + 1,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppSpacing.section),
                            itemBuilder: (_, index) => index < rowCount(list)
                                ? rowBuilder(list, index)
                                : _ListEnd(
                                    list: list,
                                    onRetry: viewModel.loadMore,
                                  ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: bottom == null
          ? null
          : Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.inset,
                vertical: AppSpacing.list,
              ),
              child: bottom,
            ),
    );
  }

  static Widget _center(Widget child) =>
      SliverFillRemaining(hasScrollBody: false, child: child);
}

/// Under the last book: the next page is loading, or could not be loaded.
class _ListEnd extends StatelessWidget {
  const _ListEnd({required this.list, required this.onRetry});

  final BookList list;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (list.isLoadingMore) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.textSecondary,
          semanticsLabel: 'Chargement des livres suivants',
        ),
      );
    }
    final error = list.moreError;
    if (error == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.list,
      children: [
        ErrorLine(error),
        OutlinedButton(onPressed: onRetry, child: const Text('Réessayer')),
      ],
    );
  }
}
