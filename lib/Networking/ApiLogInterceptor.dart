import 'dart:convert';
import 'package:dio/dio.dart';

// One block per request in the debug console: method, url, body, then status, time and body of the answer. Search the console for "API".
class ApiLogInterceptor extends Interceptor{
  static const int maxBody = 1500;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra["startedAt"] = DateTime.now().millisecondsSinceEpoch;
    print("API --> ${options.method} ${options.uri}${options.data != null ? "\nAPI     body: ${_cut(options.data)}" : ""}");
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    print("API <-- ${response.statusCode} ${response.requestOptions.method} ${response.requestOptions.uri} (${_ms(response.requestOptions)} ms)\nAPI     body: ${_cut(response.data)}");
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    print("API <-- ERROR ${err.type.name} ${err.response?.statusCode ?? ""} ${err.requestOptions.method} ${err.requestOptions.uri} (${_ms(err.requestOptions)} ms)\nAPI     message: ${err.message}${err.response != null ? "\nAPI     body: ${_cut(err.response!.data)}" : ""}");
    handler.next(err);
  }

  int _ms(RequestOptions o){
    int? start = o.extra["startedAt"];
    return start == null ? 0 : DateTime.now().millisecondsSinceEpoch - start;
  }

  String _cut(dynamic data){
    String text = data is String ? data : jsonEncode(data);
    return text.length <= maxBody ? text : "${text.substring(0, maxBody)}... (${text.length} chars)";
  }
}
