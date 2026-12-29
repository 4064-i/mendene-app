import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_providers.dart';
import '../models/user_model.dart';

final authProvider = AsyncNotifierProvider<AuthNotifier, UserModel?>(
  AuthNotifier.new,
);

class AuthNotifier extends AsyncNotifier<UserModel?> {
  @override
  Future<UserModel?> build() async {
    final client = ref.read(apiClientProvider);
    final token = await client.getToken();
    if (token == null || token.isEmpty) {
      return null;
    }

    try {
      final res = await client.dio.get('/user');
      if (res.data is Map<String, dynamic>) {
        return UserModel.fromJson(res.data as Map<String, dynamic>);
      }
      if (res.data is Map) {
        return UserModel.fromJson(Map<String, dynamic>.from(res.data as Map));
      }
      return null;
    } catch (_) {
      await client.clearToken();
      return null;
    }
  }

  Future<UserModel> login({
    required String phone,
    required String password,
  }) async {
    final client = ref.read(apiClientProvider);
    try {
      final res = await client.dio.post('/login', data: {
        'phone': phone.trim(),
        'password': password,
      });

      final data = Map<String, dynamic>.from(res.data as Map);
      final token = data['token']?.toString();
      final userJson = Map<String, dynamic>.from(data['user'] as Map);
      if (token != null && token.isNotEmpty) {
        await client.saveToken(token);
      }

      final user = UserModel.fromJson(userJson);
      state = AsyncData(user);
      return user;
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e, 'Identifiants incorrects.'));
    }
  }

  Future<UserModel> register({
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
    required String passwordConfirmation,
    required String role,
  }) async {
    final client = ref.read(apiClientProvider);
    try {
      final res = await client.dio.post('/register', data: {
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'phone': phone.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
        'role': role,
      });

      final data = Map<String, dynamic>.from(res.data as Map);
      final token = data['token']?.toString();
      final userJson = Map<String, dynamic>.from(data['user'] as Map);
      if (token != null && token.isNotEmpty) {
        await client.saveToken(token);
      }

      final user = UserModel.fromJson(userJson);
      state = AsyncData(user);
      return user;
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e, 'Inscription impossible.'));
    }
  }

  Future<void> upgradeToOwner() async {
    final client = ref.read(apiClientProvider);
    final res = await client.dio.post('/user/upgrade-role');
    if (res.data is Map) {
      state = AsyncData(
        UserModel.fromJson(Map<String, dynamic>.from(res.data as Map)),
      );
    } else {
      ref.invalidateSelf();
    }
  }

  Future<void> logout() async {
    final client = ref.read(apiClientProvider);
    try {
      await client.dio.post('/logout');
    } catch (_) {
      // Ignorer si le token a déjà expiré côté serveur.
    } finally {
      await client.clearToken();
      state = const AsyncData(null);
    }
  }

  String _extractErrorMessage(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map) {
      if (data['errors'] is Map) {
        final errors = data['errors'] as Map;
        for (final val in errors.values) {
          if (val is List && val.isNotEmpty) {
            return val.first.toString();
          }
        }
      }
      if (data['message'] != null) {
        return data['message'].toString();
      }
    }
    return fallback;
  }
}
