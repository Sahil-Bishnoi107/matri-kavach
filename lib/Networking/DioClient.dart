import 'package:dio/dio.dart';
import 'package:matri_kavach/Networking/ApiLogInterceptor.dart';
import 'package:matri_kavach/Networking/Url.dart';

Dio buildDio(){
  Dio dio = Dio(BaseOptions(
    baseUrl: apiUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    headers: {"Content-Type": "application/json",if(useDevTunnel) "ngrok-skip-browser-warning": "true"},
  ));
  dio.interceptors.add(ApiLogInterceptor());
  return dio;
}
