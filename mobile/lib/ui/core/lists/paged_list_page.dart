import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import '../widgets/async_content.dart';
import '../widgets/error_line.dart';
import '../widgets/load_error.dart';
import 'paged_list_view_model.dart';

/// Common layout of M01, M03, M05 and L01: a title, then a list that loads while the
/// user scrolls.
class PagedListPage<T> extends StatelessWidget {
  const PagedListPage({
    super.key,
    required this.title,
    this.header = const [],
    required this.list,
    required this.viewModel,
    required this.skeleton,
    required this.empty,
    required this.rowCount,
    required this.rowBuilder,
    this.rowGap = AppSpacing.section,
    this.bottom,
  });

  final String title;

  /// Between the title and the list.
  final List<Widget> header;
  final AsyncValue<PagedList<T>> list;
  final PagedListViewModel<T> viewModel;
  final Widget skeleton;
  final Widget empty;
  final int Function(PagedList<T> list) rowCount;
  final Widget Function(PagedList<T> list, int index) rowBuilder;

  /// Space between two rows.
  final double rowGap;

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
                    data: (list) => list.items.isEmpty
                        ? _center(empty)
                        : SliverList.separated(
                            itemCount: rowCount(list) + 1,
                            separatorBuilder: (_, _) =>
                                SizedBox(height: rowGap),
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

/// Under the last item: the next page is loading, or could not be loaded.
class _ListEnd extends StatelessWidget {
  const _ListEnd({required this.list, required this.onRetry});

  final PagedList<Object?> list;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (list.isLoadingMore) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.textSecondary,
          semanticsLabel: 'Chargement de la suite',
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
