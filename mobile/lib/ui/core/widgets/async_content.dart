import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Chooses what a screen shows for [value].
///
/// The loading blocks replace the content when the request changed, or after
/// an error. They do not when the same content is only refreshed.
class AsyncContent<T> extends StatelessWidget {
  const AsyncContent({
    super.key,
    required this.value,
    required this.loading,
    required this.error,
    required this.data,
  });

  final AsyncValue<T> value;
  final Widget loading;
  final Widget Function(Object error) error;
  final Widget Function(T value) data;

  @override
  Widget build(BuildContext context) => switch (value) {
    AsyncLoading() || AsyncError(isLoading: true) => loading,
    AsyncError(error: final reason) => error(reason),
    AsyncData(value: final content) => data(content),
  };
}
