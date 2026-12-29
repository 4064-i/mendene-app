import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/app_config.dart';

class ApiClient {
  static const String tokenStorageKey = 'mendene_auth_token';

  final FlutterSecureStorage storage;
  late final Dio dio;

  ApiClient({FlutterSecureStorage? secureStorage})
      : storage = secureStorage ?? const FlutterSecureStorage() {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await storage.read(key: tokenStorageKey);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            // Token invalide ou révoqué : on nettoie le stockage local.
            await storage.delete(key: tokenStorageKey);
          }
          handler.next(error);
        },
      ),
    );
  }

  Future<void> saveToken(String token) async {
    await storage.write(key: tokenStorageKey, value: token);
  }

  Future<String?> getToken() async {
    return storage.read(key: tokenStorageKey);
  }

  Future<void> clearToken() async {
    await storage.delete(key: tokenStorageKey);
  }
}
