import 'package:dio/dio.dart';

// Layer A runs fully on the phone; this client is ready for the Round 2 sync server.
Dio buildDio(){
  Dio dio = Dio(BaseOptions(
    baseUrl: "https://example.invalid/api",
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));
  dio.interceptors.add(LogInterceptor(requestBody: false,responseBody: false));
  return dio;
}
