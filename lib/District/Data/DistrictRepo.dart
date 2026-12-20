import 'package:dio/dio.dart';
import 'package:matri_kavach/District/Domain/Checkin.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/Helpers/ApiResponse.dart';

class DistrictRepo{
  final Dio dio;
  DistrictRepo(this.dio);

  DistrictData? data;
  String? lastError; // why the last load failed, shown on the error screen

  Future<ApiResponse> loadDistrict()async{
    if(data != null){return ApiResponse(statusCode: 200,data: data);}
    return refreshDistrict();
  }

  Future<ApiResponse> refreshDistrict()async{
    try{
      var res = await dio.get("/district");
      if(res.statusCode != 200){lastError = "status ${res.statusCode}"; return ApiResponse(statusCode: res.statusCode ?? 500);}
      data = DistrictData.fromApi(res.data);
      lastError = null;
      return ApiResponse(statusCode: 200,data: data);
    }
    catch(e){
      print("Exception occured while loading district : $e");
      lastError = e is DioException ? "${e.type.name} ${e.response?.statusCode ?? ""} ${e.message ?? ""}" : "$e";
      return ApiResponse(statusCode: 500);
    }
  }

  Future<ApiResponse> saveCheckin(Checkin checkin)async{
    try{
      var res = await dio.post("/district/checkins",data: checkin.toJson());
      if(res.statusCode != 200){return ApiResponse(statusCode: res.statusCode ?? 500);}
      data = DistrictData.fromApi(res.data);
      return ApiResponse(statusCode: 200,data: data);
    }
    catch(e){
      print("Exception occured while saving check-in : $e");
      return ApiResponse(statusCode: 500);
    }
  }

  Future<ApiResponse> setFull(String facilityId,bool isFull)async{
    try{
      var res = await dio.post("/district/facilities/$facilityId/full",data: {"isFull": isFull});
      if(res.statusCode != 200){return ApiResponse(statusCode: res.statusCode ?? 500);}
      data = DistrictData.fromApi(res.data);
      return ApiResponse(statusCode: 200,data: data);
    }
    catch(e){
      print("Exception occured while setting full : $e");
      return ApiResponse(statusCode: 500);
    }
  }
}
