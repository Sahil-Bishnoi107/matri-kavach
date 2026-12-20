import 'package:dio/dio.dart';
import 'package:matri_kavach/District/Data/DistrictRepo.dart';
import 'package:matri_kavach/District/Domain/Patient.dart';
import 'package:matri_kavach/Helpers/ApiResponse.dart';
import 'package:matri_kavach/Helpers/ServerClock.dart';
import 'package:matri_kavach/Referral/Domain/ReferralCase.dart';

class ReferralRepo{
  final Dio dio;
  final DistrictRepo districtRepo;
  ReferralRepo(this.dio,this.districtRepo);

  Future<ApiResponse> getCases()async{
    try{
      var res = await dio.get("/cases");
      if(res.statusCode != 200){return ApiResponse(statusCode: res.statusCode ?? 500);}
      ServerClock.sync(res.data["serverNow"]);
      List<ReferralCase> cases = [];
      for(var v in res.data["cases"]){
        cases.add(ReferralCase.fromJson(v, districtRepo.data!.facilities));
      }
      return ApiResponse(statusCode: 200,data: cases);
    }
    catch(e){
      print("Exception occured while getting cases : $e");
      return ApiResponse(statusCode: 500);
    }
  }

  Future<ApiResponse> createCase(String emergencyId,Patient patient)async{
    return _post("/cases", {"emergencyId": emergencyId,"patient": patient.toJson()});
  }

  Future<ApiResponse> changeProposal(String caseId)async{
    return _post("/cases/$caseId/change", null);
  }

  Future<ApiResponse> sendCase(String caseId)async{
    return _post("/cases/$caseId/send", null);
  }

  Future<ApiResponse> hospitalReply(String caseId,String facilityId,int reply,int? minutes)async{
    return _post("/cases/$caseId/reply", {"facilityId": facilityId,"reply": reply,"minutes": minutes});
  }

  Future<ApiResponse> chooseHospital(String caseId,String facilityId)async{
    return _post("/cases/$caseId/choose", {"facilityId": facilityId});
  }

  Future<ApiResponse> cancelCase(String caseId)async{
    return _post("/cases/$caseId/cancel", null);
  }

  Future<ApiResponse> teamReady(String caseId)async{
    return _post("/cases/$caseId/team", null);
  }

  Future<ApiResponse> closeCase(String caseId,int arrival,bool? everythingReady,String? missingItem,String? outcome)async{
    return _post("/cases/$caseId/close", {"arrival": arrival,"everythingReady": everythingReady,"missingItem": missingItem,"outcome": outcome});
  }

  Future<ApiResponse> discharge(String caseId)async{
    return _post("/cases/$caseId/discharge", null);
  }

  Future<ApiResponse> feedback(String caseId,String answer)async{
    return _post("/cases/$caseId/feedback", {"answer": answer});
  }

  Future<ApiResponse> _post(String path,Map<String, dynamic>? body)async{
    try{
      var res = await dio.post(path,data: body);
      if(res.statusCode != 200){return ApiResponse(statusCode: res.statusCode ?? 500);}
      return ApiResponse(statusCode: 200,data: ReferralCase.fromJson(res.data, districtRepo.data!.facilities));
    }
    catch(e){
      print("Exception occured while calling $path : $e");
      return ApiResponse(statusCode: 500);
    }
  }
}
