import 'package:matri_kavach/District/Domain/Patient.dart';
import 'package:matri_kavach/Referral/Domain/CaseEvent.dart';
import 'package:matri_kavach/Referral/Domain/Checklists.dart';
import 'package:matri_kavach/Referral/Domain/RoutingEngine.dart';

class CaseStatus{
  static const String draft = "DRAFT";
  static const String proposed = "PROPOSED";
  static const String sent = "SENT";
  static const String confirmed = "CONFIRMED";
  static const String teamReady = "TEAM_READY";
  static const String arrived = "ARRIVED";
  static const String closed = "CLOSED";
  static const String discharged = "DISCHARGED";
  static const String escalated = "ESCALATED";
  static const String transferred = "TRANSFERRED";
  static const String notArrived = "NOT_ARRIVED";
}

class ReferralCase{
  String id;
  Emergency emergency;
  Patient patient;
  String status;
  Proposal? proposal;
  Set<String> changed;
  Set<String> tried;
  String? primaryId;
  String? backupId;
  bool backupHeld;
  int? backupMinutes;
  String? confirmedId;
  int? readyInMin;
  DateTime? deadline;
  String stage;
  String? ambulanceId;
  bool rerouted;
  DateTime? sentAt;
  DateTime? confirmedAt;
  String? readyOnArrival;
  String? outcome;
  String? feedback;
  List<CaseEvent> events;
  ReferralCase({required this.id,required this.emergency,required this.patient,required this.status,required this.proposal,required this.changed,required this.tried,
    required this.primaryId,required this.backupId,required this.backupHeld,required this.backupMinutes,required this.confirmedId,required this.readyInMin,
    required this.deadline,required this.stage,required this.ambulanceId,required this.rerouted,required this.sentAt,required this.confirmedAt,
    required this.readyOnArrival,required this.outcome,required this.feedback,required this.events});

  bool get isOpen => status != CaseStatus.closed && status != CaseStatus.discharged && status != CaseStatus.notArrived;
  bool get isWaiting => status == CaseStatus.sent || status == CaseStatus.escalated;

  bool asks(String facilityId){
    return isWaiting && (primaryId == facilityId || backupId == facilityId);
  }

  void log(DateTime time,String actor,String type,String text){
    events.add(CaseEvent(time: time,actor: actor,type: type,text: text));
  }
}
