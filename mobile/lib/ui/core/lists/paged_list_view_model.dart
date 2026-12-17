import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../../domain/models/app_exception.dart';
import '../../../domain/models/result_page.dart';

/// The pages loaded so far.
@immutable
class PagedList<T> {
  const PagedList({
    required this.items,
    required this.nextPage,
    this.isLoadingMore = false,
    this.moreError,
  });

  final List<T> items;

  /// Null when everything is loaded.
  final int? nextPage;
  final bool isLoadingMore;

  /// The next page could not be loaded.
  final String? moreError;
}

/// List loaded page by page, and again after any of its [changes].
abstract class PagedListViewModel<T> extends AsyncNotifier<PagedList<T>> {
  @protected
  Future<ResultPage<T>> fetch(int page);

  @protected
  String idOf(T item);

  @protected
  List<ProviderListenable<Object?>> get changes;

  /// Whether other members can change the list while the user is on another
  /// screen. It is then loaded again when the user comes back.
  @protected
  bool get reloadsOnReturn => false;

  @override
  Future<PagedList<T>> build() async {
    for (final change in changes) {
      ref.listen(change, (_, _) => ref.invalidateSelf());
    }
    var isLoaded = false;
    if (reloadsOnReturn) {
      // The list is paused while the user is on another screen.
      ref.onResume(
        () => scheduleMicrotask(() {
          // Opening the screen for the first time also resumes the list.
          if (isLoaded && ref.mounted) reload();
        }),
      );
    }
    try {
      return await load();
    } finally {
      isLoaded = true;
    }
  }

  /// Loads the beginning of the list.
  @protected
  Future<PagedList<T>> load() async {
    var list = _add(const [], await fetch(0), page: 0);
    // [fetch] can leave items out, and a list that does not fill the screen
    // cannot be scrolled to load the rest.
    while (list.items.length < ResultPage.size ~/ 2 && list.nextPage != null) {
      final page = list.nextPage!;
      list = _add(list.items, await fetch(page), page: page);
    }
    return list;
  }

  /// Starts loading everything the screen shows again.
  @protected
  void reload() => ref.invalidateSelf();

  /// Loads the first page again. Completes when it is there, or has failed.
  Future<void> refresh() async {
    reload();
    try {
      await future;
    } on Exception {
      // The screen shows the error of the state.
    }
  }

  Future<void> loadMore() async {
    final list = state.value;
    final page = list?.nextPage;
    if (state.isLoading || list == null || page == null || list.isLoadingMore) {
      return;
    }
    final waiting = PagedList(
      items: list.items,
      nextPage: page,
      isLoadingMore: true,
    );
    state = AsyncData(waiting);
    PagedList<T> next;
    try {
      next = _add(list.items, await fetch(page), page: page);
    } on AppException catch (error) {
      next = PagedList(
        items: list.items,
        nextPage: page,
        moreError: error.message,
      );
    }
    // Another search has started since: this answer comes too late.
    if (ref.mounted && identical(state.value, waiting) && !state.isLoading) {
      state = AsyncData(next);
    }
  }

  PagedList<T> _add(List<T> items, ResultPage<T> answer, {required int page}) {
    final ids = {for (final item in items) idOf(item)};
    return PagedList(
      items: [
        ...items,
        // A new item moves the others to the next page in the meantime.
        for (final item in answer.items)
          if (!ids.contains(idOf(item))) item,
      ],
      nextPage: (page + 1) * ResultPage.size < answer.total ? page + 1 : null,
    );
  }
}
