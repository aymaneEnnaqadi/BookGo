import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Replaces the network below dio, with the answers of the API contract.
class FakeServer implements HttpClientAdapter {
  FakeServer(this.answer);

  int status = 200;
  Object answer;
  late RequestOptions request;
  late String body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    final bytes = [
      if (requestStream != null)
        for (final part in await requestStream.toList()) ...part,
    ];
    body = utf8.decode(bytes, allowMalformed: true);
    final answer = this.answer;
    if (answer is Uint8List) return ResponseBody.fromBytes(answer, status);
    return ResponseBody.fromString(
      jsonEncode(answer),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
