import 'package:dio/dio.dart';
import 'package:matri_kavach/Call/Domain/CallJoin.dart';
import 'package:matri_kavach/Call/Domain/CallParty.dart';
import 'package:matri_kavach/Call/Domain/CallSession.dart';
import 'package:matri_kavach/Helpers/ApiResponse.dart';

class CallRepo{
  final Dio dio;
  CallRepo(this.dio);

  Future<ApiResponse> getParties()async{
    try{
      var res = await dio.get("/calls/parties");
      if(res.statusCode != 200){return ApiResponse(statusCode: res.statusCode ?? 500);}
      List<CallParty> parties = [];
      for(var v in res.data){
        parties.add(CallParty.fromJson(v));
      }
      return ApiResponse(statusCode: 200,data: parties);
    }
    catch(e){
      print("Exception occured while getting call parties : $e");
      return ApiResponse(statusCode: 500);
    }
  }

  Future<ApiResponse> startCall(String from,String to,String? caseId)async{
    try{
      var res = await dio.post("/calls",data: {"from": from,"to": to,"caseId": caseId});
      if(res.statusCode != 200){return ApiResponse(statusCode: res.statusCode ?? 500);}
      return ApiResponse(statusCode: 200,data: CallJoin.fromJson(res.data));
    }
    catch(e){
      print("Exception occured while starting call : $e");
      return _failed(e);
    }
  }

  Future<ApiResponse> acceptCall(String party,int callId)async{
    try{
      var res = await dio.post("/calls/$callId/accept",data: {"party": party});
      if(res.statusCode != 200){return ApiResponse(statusCode: res.statusCode ?? 500);}
      return ApiResponse(statusCode: 200,data: CallJoin.fromJson(res.data));
    }
    catch(e){
      print("Exception occured while accepting call : $e");
      return _failed(e);
    }
  }

  Future<ApiResponse> declineCall(String party,int callId)async{
    try{
      var res = await dio.post("/calls/$callId/decline",data: {"party": party});
      if(res.statusCode != 200){return ApiResponse(statusCode: res.statusCode ?? 500);}
      return ApiResponse(statusCode: 200);
    }
    catch(e){
      print("Exception occured while declining call : $e");
      return ApiResponse(statusCode: 500);
    }
  }

  Future<ApiResponse> endCall(String party,int callId)async{
    try{
      var res = await dio.post("/calls/$callId/end",data: {"party": party});
      if(res.statusCode != 200){return ApiResponse(statusCode: res.statusCode ?? 500);}
      return ApiResponse(statusCode: 200);
    }
    catch(e){
      print("Exception occured while ending call : $e");
      return ApiResponse(statusCode: 500);
    }
  }

  Future<ApiResponse> endStaleCalls(String party)async{
    try{
      var res = await dio.post("/calls/end-stale",data: {"party": party});
      if(res.statusCode != 200){return ApiResponse(statusCode: res.statusCode ?? 500);}
      return ApiResponse(statusCode: 200);
    }
    catch(e){
      print("Exception occured while ending stale calls : $e");
      return ApiResponse(statusCode: 500);
    }
  }

  Future<ApiResponse> getCall(String party,int callId)async{
    try{
      var res = await dio.get("/calls/$callId",queryParameters: {"party": party});
      if(res.statusCode != 200){return ApiResponse(statusCode: res.statusCode ?? 500);}
      return ApiResponse(statusCode: 200,data: CallSession.fromJson(res.data));
    }
    catch(e){
      print("Exception occured while getting call : $e");
      return ApiResponse(statusCode: 500);
    }
  }

  // keeps the server's own reason ("their app is not open", "Agora:AppId is missing") so the screen can show it
  ApiResponse _failed(Object e){
    if(e is DioException && e.response != null){
      dynamic body = e.response!.data;
      String? message = body is Map ? body["error"] : null;
      return ApiResponse(statusCode: e.response!.statusCode ?? 500,error: message);
    }
    return ApiResponse(statusCode: 500);
  }
}
