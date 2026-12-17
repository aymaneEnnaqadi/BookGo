import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/incident_model.dart';
import 'api_client.dart';

final incidentApiProvider = Provider<IncidentApi>(
  (ref) => IncidentApi(ref.watch(dioProvider)),
);

/// Problem reports, kept by Delivery Service.
class IncidentApi {
  const IncidentApi(this._dio);

  final Dio _dio;

  Future<IncidentModel> report({
    required String borrowingId,
    required String? deliveryId,
    required String category,
    required String description,
  }) => guardApiCall(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/incidents',
      data: {
        'borrowingId': borrowingId,
        'deliveryId': deliveryId,
        'category': category,
        'description': description,
      },
    );
    return IncidentModel.fromJson(response.data!);
  });

  /// The reports of the user for [borrowingId], the newest first.
  Future<List<IncidentModel>> search({
    required String borrowingId,
    required int size,
  }) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/incidents',
      queryParameters: {'borrowingId': borrowingId, 'page': 0, 'size': size},
    );
    return [
      for (final incident in response.data!['content'] as List)
        IncidentModel.fromJson(incident as Map<String, dynamic>),
    ];
  });
}
