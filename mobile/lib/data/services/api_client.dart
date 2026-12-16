import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/app_exception.dart';
import '../models/api_error_model.dart';
import '../repositories/session_repository.dart';
import 'token_storage.dart';

const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');

/// Gateway URL. Override it for a physical device with
/// `--dart-define=API_BASE_URL=http://<computer-ip>:8080/api/v1`.
String get apiBaseUrl {
  if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
  // The Android emulator reaches the host machine through 10.0.2.2.
  final host = defaultTargetPlatform == TargetPlatform.android
      ? '10.0.2.2'
      : 'localhost';
  return 'http://$host:8080/api/v1';
}

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );
  dio.interceptors.add(
    AuthInterceptor(
      ref.watch(tokenStorageProvider),
      onTokenRefused: ref.read(sessionRepositoryProvider.notifier).expire,
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});

/// Adds the JWT to every request except the public `/auth/` routes, and
/// reports the token when the server refuses it.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenStorage, {required this.onTokenRefused});

  static const _prefix = 'Bearer ';

  final TokenStorage _tokenStorage;
  final Future<void> Function(String token) onTokenRefused;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!options.path.startsWith('/auth/')) {
      final token = await _tokenStorage.read();
      if (token != null) options.headers['Authorization'] = '$_prefix$token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final sent = err.requestOptions.headers['Authorization'];
    if (err.response?.statusCode == 401 && sent is String) {
      await onTokenRefused(sent.substring(_prefix.length));
    }
    handler.next(err);
  }
}

/// Runs a dio call and turns its failures into an [AppException].
/// Every API service wraps its calls with this.
Future<T> guardApiCall<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (e) {
    throw _toAppException(e);
  }
}

AppException _toAppException(DioException e) {
  if (e.response == null) {
    return const AppException(
      code: AppException.networkCode,
      message: 'Connexion au serveur impossible. Vérifiez votre réseau, puis réessayez.',
    );
  }
  final error = ApiErrorModel.tryParse(e.response!.data);
  if (error == null) {
    return const AppException(
      code: AppException.unknownCode,
      message: 'Une erreur est survenue. Réessayez plus tard.',
    );
  }
  return AppException(
    code: error.code,
    message: error.message,
    fieldErrors: error.fieldErrors,
  );
}
