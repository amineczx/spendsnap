import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/token_storage.dart';
import 'user.dart';

class AuthRepository {
  AuthRepository({
    required ApiClient apiClient,
    required TokenStorage tokenStorage,
  }) : _api = apiClient,
       _tokens = tokenStorage;

  final ApiClient _api;
  final TokenStorage _tokens;

  Stream<void> get sessionExpired => _api.sessionExpired;

  /// Returns the signed-in user, or null when there is no valid token.
  Future<User?> currentUser() async {
    if (await _tokens.read() == null) return null;
    try {
      return await _fetchMe();
    } on ApiException catch (error) {
      // The interceptor already dropped the rejected token.
      if (error.statusCode == 401) return null;
      rethrow;
    }
  }

  Future<User> login({required String email, required String password}) async {
    final data = await _guard(
      () => _api.dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {'email': email, 'password': password},
      ),
    );
    await _tokens.write(data['access_token'] as String);
    return _fetchMe();
  }

  Future<User> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await _guard(
      () => _api.dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: {'name': name, 'email': email, 'password': password},
      ),
    );
    return login(email: email, password: password);
  }

  Future<void> logout() => _tokens.clear();

  Future<User> _fetchMe() async => User.fromJson(
    await _guard(() => _api.dio.get<Map<String, dynamic>>('/auth/me')),
  );

  Future<Map<String, dynamic>> _guard(
    Future<Response<Map<String, dynamic>>> Function() request,
  ) async {
    try {
      return (await request()).data!;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}
