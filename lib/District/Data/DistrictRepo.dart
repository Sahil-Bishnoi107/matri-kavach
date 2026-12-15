import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:matri_kavach/District/Domain/Checkin.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/Helpers/ApiResponse.dart';

// Layer A: the district lives on the phone (bundled JSON + in-memory check-ins). Round 2 syncs it through dio/Firestore.
class DistrictRepo{
  final Dio dio;
  DistrictRepo(this.dio);

  DistrictData? data;

  Future<ApiResponse> loadDistrict()async{
    try{
      if(data != null){return ApiResponse(statusCode: 200,data: data);}
      String raw = await rootBundle.loadString("assets/data/district.json");
      DateTime seed = DateTime.now().subtract(const Duration(hours: 2,minutes: 40));
      data = DistrictData.fromJson(jsonDecode(raw), seed);
      return ApiResponse(statusCode: 200,data: data);
    }
    catch(e){
      print("Exception occured while loading district : $e");
      return ApiResponse(statusCode: 500);
    }
  }

  Future<ApiResponse> saveCheckin(Checkin checkin)async{
    try{
      if(data == null){return ApiResponse(statusCode: 500);}
      data!.checkins[checkin.facilityId] = checkin;
      return ApiResponse(statusCode: 200,data: data);
    }
    catch(e){
      print("Exception occured while saving check-in : $e");
      return ApiResponse(statusCode: 500);
    }
  }

  Future<ApiResponse> setFull(String facilityId,bool isFull)async{
    try{
      if(data == null){return ApiResponse(statusCode: 500);}
      if(isFull){data!.fullAt[facilityId] = DateTime.now();}
      else{data!.fullAt.remove(facilityId);}
      return ApiResponse(statusCode: 200,data: data);
    }
    catch(e){
      print("Exception occured while setting full : $e");
      return ApiResponse(statusCode: 500);
    }
  }
}
