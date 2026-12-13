import 'dart:async';

import 'package:dio/dio.dart';

import 'api_config.dart';
import 'token_storage.dart';

/// Dio client that adds the stored token and reports expired sessions.
class ApiClient {
  ApiClient({required TokenStorage tokenStorage, Dio? dio})
    : dio = dio ?? Dio() {
    this.dio.options
      ..baseUrl = apiUrl
      ..connectTimeout = const Duration(seconds: 10)
      ..receiveTimeout = const Duration(seconds: 20);
    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await tokenStorage.read();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final sentToken = error.requestOptions.headers['Authorization'];
          if (error.response?.statusCode == 401 && sentToken != null) {
            // Ignore late answers to requests made with an older token.
            final current = await tokenStorage.read();
            if (current != null && sentToken == 'Bearer $current') {
              await tokenStorage.clear();
              _sessionExpired.add(null);
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  final Dio dio;
  final _sessionExpired = StreamController<void>.broadcast();

  Stream<void> get sessionExpired => _sessionExpired.stream;
}
