import 'package:dio/dio.dart';
import 'package:matri_kavach/Helpers/ApiResponse.dart';
import 'package:matri_kavach/Referral/Domain/ReferralCase.dart';

// Layer A keeps cases on this phone only; Round 2 writes them to Firestore so every role's phone sees them.
class ReferralRepo{
  final Dio dio;
  ReferralRepo(this.dio);

  List<ReferralCase> cases = [];
  int counter = 0;

  String newCaseId(){
    counter++;
    return "MK-${(1000 + counter).toString()}";
  }

  Future<ApiResponse> getCases()async{
    try{
      return ApiResponse(statusCode: 200,data: List<ReferralCase>.from(cases));
    }
    catch(e){
      print("Exception occured while getting cases : $e");
      return ApiResponse(statusCode: 500);
    }
  }

  Future<ApiResponse> saveCase(ReferralCase c)async{
    try{
      if(!cases.contains(c)){cases.insert(0, c);}
      return ApiResponse(statusCode: 200,data: List<ReferralCase>.from(cases));
    }
    catch(e){
      print("Exception occured while saving case : $e");
      return ApiResponse(statusCode: 500);
    }
  }
}
