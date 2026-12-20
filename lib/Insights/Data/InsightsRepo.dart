import 'package:dio/dio.dart';
import 'package:matri_kavach/Helpers/ApiResponse.dart';
import 'package:matri_kavach/Insights/Domain/Impact.dart';
import 'package:matri_kavach/Insights/Domain/ResourceGaps.dart';
import 'package:matri_kavach/SecureStorage.dart';

class InsightsRepo{
  final Dio dio;
  final SecureStorage storage;
  InsightsRepo(this.dio,this.storage);

  // reports need the signed-in district officer's token; 401 and 403 come back as status codes, not exceptions
  Future<Options> _options()async{
    String? token = await storage.readToken();
    return Options(validateStatus: (s) => s != null && s < 500,headers: token == null ? null : {"Authorization": "Bearer $token"});
  }

  Future<ApiResponse> getImpact(String source)async{
    try{
      var res = await dio.get("/insights/impact",queryParameters: {"source": source},options: await _options());
      if(res.statusCode != 200){return ApiResponse(statusCode: res.statusCode ?? 500);}
      return ApiResponse(statusCode: 200,data: Impact.fromJson(res.data));
    }
    catch(e){
      print("Exception occured while getting impact : $e");
      return ApiResponse(statusCode: 500);
    }
  }

  Future<ApiResponse> getGaps(String source)async{
    try{
      var res = await dio.get("/insights/gaps",queryParameters: {"source": source},options: await _options());
      if(res.statusCode != 200){return ApiResponse(statusCode: res.statusCode ?? 500);}
      return ApiResponse(statusCode: 200,data: ResourceGaps.fromJson(res.data));
    }
    catch(e){
      print("Exception occured while getting resource gaps : $e");
      return ApiResponse(statusCode: 500);
    }
  }

  Future<ApiResponse> getGapsCsv(String source)async{
    try{
      Options o = await _options();
      o.responseType = ResponseType.plain;
      var res = await dio.get("/insights/gaps.csv",queryParameters: {"source": source},options: o);
      if(res.statusCode != 200){return ApiResponse(statusCode: res.statusCode ?? 500);}
      return ApiResponse(statusCode: 200,data: res.data.toString());
    }
    catch(e){
      print("Exception occured while getting the report file : $e");
      return ApiResponse(statusCode: 500);
    }
  }
}