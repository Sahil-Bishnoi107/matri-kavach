import 'package:matri_kavach/Referral/Domain/ReferralCase.dart';

class ReferralStates {}

class InitialReferralState extends ReferralStates{}

class LoadedReferralState extends ReferralStates{
  List<ReferralCase> cases;
  String? lastCreatedId;
  DateTime now;
  LoadedReferralState({required this.cases,required this.lastCreatedId,required this.now});

  ReferralCase? byId(String id){
    for(ReferralCase c in cases){
      if(c.id == id){return c;}
    }
    return null;
  }
}

class ErrorReferralState extends ReferralStates{}
