import 'package:dio/dio.dart';

// One line per request in the debug console: method, url, status and time. Bodies are never printed: they hold mothers' details and sign-in data.
class ApiLogInterceptor extends Interceptor{
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra["startedAt"] = DateTime.now().millisecondsSinceEpoch;
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    print("API ${response.statusCode} ${response.requestOptions.method} ${response.requestOptions.uri.path} (${_ms(response.requestOptions)} ms)");
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    print("API ERROR ${err.type.name} ${err.response?.statusCode ?? ""} ${err.requestOptions.method} ${err.requestOptions.uri.path} (${_ms(err.requestOptions)} ms)");
    handler.next(err);
  }

  int _ms(RequestOptions o){
    int? start = o.extra["startedAt"];
    return start == null ? 0 : DateTime.now().millisecondsSinceEpoch - start;
  }
}