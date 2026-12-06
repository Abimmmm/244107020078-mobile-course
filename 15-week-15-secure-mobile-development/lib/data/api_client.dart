import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Logging hanya aktif di debug dan tidak pernah mencetak body/header,
/// sehingga token atau data pengguna tidak masuk ke log.
Dio createDio({bool enableLogging = kDebugMode}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://jsonplaceholder.typicode.com',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Accept': 'application/json'},
    ),
  );

  if (enableLogging) {
    dio.interceptors.add(
      LogInterceptor(
        requestHeader: false,
        requestBody: false,
        responseHeader: false,
        responseBody: false,
      ),
    );
  }

  return dio;
}
