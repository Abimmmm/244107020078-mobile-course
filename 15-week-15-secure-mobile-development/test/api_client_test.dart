import 'package:campus_notes/data/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('logging nonaktif tidak menambahkan interceptor', () {
    final dio = createDio(enableLogging: false);

    expect(dio.interceptors.whereType<LogInterceptor>(), isEmpty);
  });

  test('logging debug tidak mencetak header maupun body', () {
    final dio = createDio(enableLogging: true);
    final interceptors = dio.interceptors.whereType<LogInterceptor>().toList();

    expect(interceptors, hasLength(1));
    expect(interceptors.single.requestHeader, isFalse);
    expect(interceptors.single.requestBody, isFalse);
    expect(interceptors.single.responseHeader, isFalse);
    expect(interceptors.single.responseBody, isFalse);
  });
}
