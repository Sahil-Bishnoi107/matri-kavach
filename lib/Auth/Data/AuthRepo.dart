import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:matri_kavach/Auth/Domain/Account.dart';
import 'package:matri_kavach/Helpers/ApiResponse.dart';
import 'package:matri_kavach/SecureStorage.dart';

class AuthRepo{
  final Dio dio;
  final SecureStorage storage;
  AuthRepo(this.dio,this.storage);

  // a wrong password or an old token comes back as 401, so let 4xx through instead of throwing
  Options _options({String? token}){
    return Options(validateStatus: (s) => s != null && s < 500,headers: token == null ? null : {"Authorization": "Bearer $token"});
  }

  Future<ApiResponse> login(String phone,String password)async{
    try{
      var res = await dio.post("/auth/login",data: {"phone": phone,"password": password},options: _options());
      if(res.statusCode != 200){return ApiResponse(statusCode: res.statusCode ?? 500);}
      Account account = Account.fromJson(res.data["account"]);
      await storage.saveSession(res.data["token"], jsonEncode(account.toJson()));
      return ApiResponse(statusCode: 200,data: account);
    }
    catch(e){
      print("Exception occured while signing in : $e");
      return ApiResponse(statusCode: 500);
    }
  }

  // the saved sign-in: asks the server if the token is still good, and uses the saved account when the server can't be reached
  Future<ApiResponse> restoreSession()async{
    String? token;
    try{
      token = await storage.readToken();
      if(token == null){return ApiResponse(statusCode: 401);}
      var res = await dio.get("/auth/me",options: _options(token: token));
      if(res.statusCode == 401){await storage.clear(); return ApiResponse(statusCode: 401);}
      if(res.statusCode != 200){return await _savedAccount();}
      Account account = Account.fromJson(res.data);
      await storage.saveSession(token, jsonEncode(account.toJson()));
      return ApiResponse(statusCode: 200,data: account);
    }
    catch(e){
      print("Exception occured while restoring sign-in : $e");
      if(token == null){return ApiResponse(statusCode: 401);}
      return _savedAccount();
    }
  }

  Future<ApiResponse> _savedAccount()async{
    try{
      String? saved = await storage.readAccount();
      if(saved == null){return ApiResponse(statusCode: 401);}
      return ApiResponse(statusCode: 200,data: Account.fromJson(jsonDecode(saved)));
    }
    catch(e){
      print("Exception occured while reading saved account : $e");
      return ApiResponse(statusCode: 401);
    }
  }

  Future<ApiResponse> logout()async{
    try{
      String? token = await storage.readToken();
      await storage.clear();
      if(token != null){await dio.post("/auth/logout",options: _options(token: token));}
      return ApiResponse(statusCode: 200);
    }
    catch(e){
      print("Exception occured while signing out : $e");
      return ApiResponse(statusCode: 200);
    }
  }
}