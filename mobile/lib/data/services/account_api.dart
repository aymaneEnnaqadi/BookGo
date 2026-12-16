import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/auth_model.dart';
import '../models/user_model.dart';
import 'api_client.dart';

final accountApiProvider = Provider<AccountApi>(
  (ref) => AccountApi(ref.watch(dioProvider)),
);

/// Account routes of User Service.
class AccountApi {
  const AccountApi(this._dio);

  final Dio _dio;

  Future<UserModel> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) => guardApiCall(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/register',
      data: {
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'password': password,
      },
    );
    return UserModel.fromJson(response.data!);
  });

  Future<AuthModel> login({required String email, required String password}) =>
      guardApiCall(() async {
        final response = await _dio.post<Map<String, dynamic>>(
          '/auth/login',
          data: {'email': email, 'password': password},
        );
        return AuthModel.fromJson(response.data!);
      });

  Future<UserModel> getProfile() => guardApiCall(() async {
    final response = await _dio.get<Map<String, dynamic>>('/users/me');
    return UserModel.fromJson(response.data!);
  });

  Future<UserModel> updateProfile({
    required String fullName,
    required String email,
    required String phone,
  }) => guardApiCall(() async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/users/me',
      data: {'fullName': fullName, 'email': email, 'phone': phone},
    );
    return UserModel.fromJson(response.data!);
  });
}
