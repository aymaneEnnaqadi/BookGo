import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/delivery_model.dart';
import 'api_client.dart';

final deliveryApiProvider = Provider<DeliveryApi>(
  (ref) => DeliveryApi(ref.watch(dioProvider)),
);

/// Price and mission routes of Delivery Service.
class DeliveryApi {
  const DeliveryApi(this._dio);

  final Dio _dio;

  Future<String> getMinimumPrice() => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>('/pricing');
    return response.data!['minimumPrice'] as String;
  });

  /// [key] becomes the id of the mission.
  Future<DeliveryModel> create({
    required String key,
    required String borrowingId,
    required String type,
    required String borrowerAddress,
    required String proposedPrice,
  }) => guardApiCall(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/deliveries',
      data: {
        'borrowingId': borrowingId,
        'type': type,
        'borrowerAddress': borrowerAddress,
        'proposedPrice': proposedPrice,
      },
      options: Options(headers: {'Idempotency-Key': key}),
    );
    return DeliveryModel.fromJson(response.data!);
  });

  Future<DeliveryPageModel> search({
    required String scope,
    required List<String> statuses,
    required int page,
    required int size,
  }) => _getPage('/deliveries', {
    'scope': scope,
    // Sent as status=ASSIGNED&status=PICKED_UP.
    'status': statuses,
    'page': page,
    'size': size,
  });

  Future<DeliveryPageModel> getAvailable({
    required int page,
    required int size,
  }) => _getPage('/deliveries/available', {'page': page, 'size': size});

  Future<DeliveryPageModel> _getPage(
    String path,
    Map<String, Object> parameters,
  ) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      path,
      queryParameters: parameters,
    );
    return DeliveryPageModel.fromJson(response.data!);
  });

  Future<MissionModel> getDelivery(String id) => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>('/deliveries/$id');
    return MissionModel.fromJson(response.data!);
  });

  Future<DeliveryModel> accept(String id) => guardApiCall(() async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/deliveries/$id/accept',
    );
    return DeliveryModel.fromJson(response.data!);
  });

  Future<void> refuse(String id) =>
      guardApiCall(() => _dio.post<void>('/deliveries/$id/refuse'));

  Future<String> getCode(String id, {required String operation}) =>
      guardApiCall(() async {
        final response = await _dio.get<Map<String, dynamic>>(
          '/deliveries/$id/code',
          queryParameters: {'operation': operation},
        );
        return response.data!['code'] as String;
      });
}
