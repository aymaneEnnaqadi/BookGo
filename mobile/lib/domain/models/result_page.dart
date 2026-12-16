/// One page of a list of the server.
class ResultPage<T> {
  const ResultPage({required this.items, required this.total});

  /// Number of items asked for each page.
  static const size = 20;

  final List<T> items;

  /// Number of items in all the pages.
  final int total;
}
