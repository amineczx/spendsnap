import 'package:dio/dio.dart';

import 'api_exception.dart';

/// Turns transport errors into messages that can be shown.
Future<T> guard<T>(Future<Response<T>> Function() request) async {
  try {
    return (await request()).data as T;
  } on DioException catch (error) {
    // Error bodies of byte requests are not decoded: only the status is left.
    throw ApiException.fromDio(error);
  }
}
