import 'package:dio/dio.dart';

/// Error with a message that can be shown to the user.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  factory ApiException.fromDio(DioException error) {
    final status = error.response?.statusCode;
    if (status == null) {
      return const ApiException('Impossible de joindre le serveur.');
    }
    final data = error.response?.data;
    final detail = data is Map ? data['detail'] : null;
    final message = switch (detail) {
      final String text => text,
      _ when status == 422 => 'Certaines informations sont invalides.',
      _ => 'Erreur du serveur ($status).',
    };
    return ApiException(message, statusCode: status);
  }

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
