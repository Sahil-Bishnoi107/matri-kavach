import 'package:matri_kavach/District/Domain/Patient.dart';

class ReferralEvents {}

class LoadCasesEvent extends ReferralEvents{}

class CreateCaseEvent extends ReferralEvents{
  String emergencyId;
  Patient patient;
  CreateCaseEvent({required this.emergencyId,required this.patient});
}

class ChangeProposalEvent extends ReferralEvents{
  String caseId;
  ChangeProposalEvent({required this.caseId});
}

class SendCaseEvent extends ReferralEvents{
  String caseId;
  SendCaseEvent({required this.caseId});
}

class HospitalReplyEvent extends ReferralEvents{
  String caseId;
  String facilityId;
  int reply;
  int? minutes;
  HospitalReplyEvent({required this.caseId,required this.facilityId,required this.reply,this.minutes});
}

class TickEvent extends ReferralEvents{}

class CancelCaseEvent extends ReferralEvents{
  String caseId;
  CancelCaseEvent({required this.caseId});
}

class TeamReadyEvent extends ReferralEvents{
  String caseId;
  TeamReadyEvent({required this.caseId});
}

class CloseCaseEvent extends ReferralEvents{
  String caseId;
  int arrival;
  bool? everythingReady;
  String? missingItem;
  String? outcome;
  CloseCaseEvent({required this.caseId,required this.arrival,this.everythingReady,this.missingItem,this.outcome});
}

class ChooseHospitalEvent extends ReferralEvents{
  String caseId;
  String facilityId;
  ChooseHospitalEvent({required this.caseId,required this.facilityId});
}

class DischargeEvent extends ReferralEvents{
  String caseId;
  DischargeEvent({required this.caseId});
}

class FeedbackEvent extends ReferralEvents{
  String caseId;
  String answer;
  FeedbackEvent({required this.caseId,required this.answer});
}
