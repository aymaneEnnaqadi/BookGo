import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/driver_model.dart';
import 'api_client.dart';

final driverApiProvider = Provider<DriverApi>(
  (ref) => DriverApi(ref.watch(dioProvider)),
);

/// Driver routes of User Service.
class DriverApi {
  const DriverApi(this._dio);

  final Dio _dio;

  Future<DriverModel> getOwnProfile() => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>('/drivers/me');
    return DriverModel.fromJson(response.data!);
  });

  Future<DriverModel> apply({required String vehicleType}) =>
      guardApiCall(() async {
        final response = await _dio.post<Map<String, dynamic>>(
          '/drivers/apply',
          data: {'vehicleType': vehicleType},
        );
        return DriverModel.fromJson(response.data!);
      });

  Future<DriverModel> setAvailable({required bool isAvailable}) =>
      guardApiCall(() async {
        final response = await _dio.patch<Map<String, dynamic>>(
          '/drivers/availability',
          data: {'available': isAvailable},
        );
        return DriverModel.fromJson(response.data!);
      });
}
