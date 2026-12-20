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

// a tap reached the server and was saved
class ActionDoneReferralState extends LoadedReferralState{
  String caseId;
  String action;
  ActionDoneReferralState({required super.cases,required super.lastCreatedId,required super.now,required this.caseId,required this.action});
}

// a tap did not reach the server; the screen keeps what it had
class ActionFailedReferralState extends LoadedReferralState{
  String caseId;
  String action;
  ActionFailedReferralState({required super.cases,required super.lastCreatedId,required super.now,required this.caseId,required this.action});
}

class ErrorReferralState extends ReferralStates{}
