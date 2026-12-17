import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

extension ReloadOnReturn on Ref {
  /// Runs [load], then calls [reload] each time the user comes back to the
  /// screen: other members can have changed its content in the meantime.
  Future<T> reloadingOnReturn<T>(
    Future<T> Function() load, {
    required void Function() reload,
  }) async {
    var isLoaded = false;
    // The provider is paused while the user is on another screen.
    onResume(
      () => scheduleMicrotask(() {
        // Opening the screen for the first time also resumes it.
        if (isLoaded && mounted) reload();
      }),
    );
    try {
      return await load();
    } finally {
      isLoaded = true;
    }
  }
}
