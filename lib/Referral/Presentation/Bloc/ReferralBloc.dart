import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/District/Data/DistrictRepo.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/Referral/Data/ReferralRepo.dart';
import 'package:matri_kavach/Referral/Domain/Checklists.dart';
import 'package:matri_kavach/Referral/Domain/ReferralCase.dart';
import 'package:matri_kavach/Referral/Domain/RoutingEngine.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralEvents.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralStates.dart';

class ReferralBloc extends Bloc<ReferralEvents, ReferralStates>{
  final ReferralRepo referralRepo;
  final DistrictRepo districtRepo;
  static const Duration replyWindow = Duration(seconds: 120);
  static const Duration callWait = Duration(seconds: 60);
  Timer? ticker;
  String? lastCreatedId;

  ReferralBloc(this.referralRepo,this.districtRepo) : super(InitialReferralState()){
    on<LoadCasesEvent>(_onLoad);
    on<CreateCaseEvent>(_onCreate);
    on<ChangeProposalEvent>(_onChange);
    on<SendCaseEvent>(_onSend);
    on<HospitalReplyEvent>(_onReply);
    on<TickEvent>(_onTick);
    on<SkipWaitEvent>(_onSkip);
    on<TeamReadyEvent>(_onTeam);
    on<CloseCaseEvent>(_onClose);
    on<DischargeEvent>(_onDischarge);
    on<FeedbackEvent>(_onFeedback);
    ticker = Timer.periodic(const Duration(seconds: 1), (_) => add(TickEvent()));
  }

  @override
  Future<void> close() {
    ticker?.cancel();
    return super.close();
  }

  DistrictData get _d => districtRepo.data!;

  String _name(String? id) => id == null ? "-" : _d.facility(id).name;

  ReferralCase? _find(String id){
    for(ReferralCase c in referralRepo.cases){
      if(c.id == id){return c;}
    }
    return null;
  }

  Future<void> _emitCases(Emitter<ReferralStates> emit)async{
    var res = await referralRepo.getCases();
    if(res.statusCode != 200){ emit(ErrorReferralState()); return; }
    List<ReferralCase> cases = res.data;
    emit(LoadedReferralState(cases: cases,lastCreatedId: lastCreatedId,now: DateTime.now()));
  }

  Proposal _propose(ReferralCase c,DateTime now){
    return RoutingEngine.propose(_d.facilities, _d.checkins, _d.fullAt, c.emergency, c.patient.bloodGroup, {...c.tried, ...c.changed}, now);
  }

  FacilityStatus? _next(ReferralCase c,DateTime now){
    return RoutingEngine.next(_d.facilities, _d.checkins, _d.fullAt, c.emergency, c.patient.bloodGroup, {...c.tried, ...c.changed}, now);
  }

  Future<void> _onLoad(LoadCasesEvent event,Emitter<ReferralStates> emit)async{
    var res = await districtRepo.loadDistrict();
    if(res.statusCode != 200){ emit(ErrorReferralState()); return; }
    await _emitCases(emit);
  }

  Future<void> _onCreate(CreateCaseEvent event,Emitter<ReferralStates> emit)async{
    DateTime now = DateTime.now();
    Emergency em = Checklists.emergency(event.emergencyId);
    ReferralCase c = ReferralCase(id: referralRepo.newCaseId(),emergency: em,patient: event.patient,status: CaseStatus.draft,proposal: null,changed: {},tried: {},
      primaryId: null,backupId: null,backupHeld: false,backupMinutes: null,confirmedId: null,readyInMin: null,deadline: null,stage: "",ambulanceId: null,
      rerouted: false,sentAt: null,confirmedAt: null,readyOnArrival: null,outcome: null,feedback: null,events: []);
    c.log(now, "Nurse ${_d.phc.nurse}", "DRAFT", "Emergency picked: ${em.label}. Blood group ${event.patient.bloodGroup ?? "unknown"}.");
    if(em.routed){
      c.proposal = _propose(c, now);
      c.status = CaseStatus.proposed;
      _logProposal(c, now);
    }
    else{
      c.log(now, "System", "NOT_ROUTED", "Other emergency is never routed. Call the doctor now.");
    }
    lastCreatedId = c.id;
    var res = await referralRepo.saveCase(c);
    if(res.statusCode != 200){ emit(ErrorReferralState()); return; }
    await _emitCases(emit);
  }

  void _logProposal(ReferralCase c,DateTime now){
    Proposal p = c.proposal!;
    List<String> skipped = [];
    for(FacilityStatus s in p.skipped){
      skipped.add("${s.facility.name}: ${s.reason(c.patient.bloodGroup)}");
    }
    if(p.proposed != null){
      c.log(now, "Engine", "PROPOSED", "Proposed ${p.proposed!.facility.name} (${p.proposed!.eta} min)${p.backup != null ? ", backup ${p.backup!.facility.name}" : ""}.${skipped.isNotEmpty ? " Skipped: ${skipped.join("; ")}." : ""}");
    }
    else if(p.fallback != null){
      c.log(now, "Engine", "PROPOSED", "Nobody ready. ${p.fallback!.facility.name} proposed as fallback; it must confirm too.");
    }
  }

  Future<void> _onChange(ChangeProposalEvent event,Emitter<ReferralStates> emit)async{
    ReferralCase? c = _find(event.caseId);
    if(c == null || c.proposal?.proposed == null){ return; }
    DateTime now = DateTime.now();
    String rejected = c.proposal!.proposed!.facility.id;
    c.changed.add(rejected);
    c.log(now, "Nurse ${_d.phc.nurse}", "CHANGE", "Nurse pressed CHANGE: ${_name(rejected)} rejected.");
    c.proposal = _propose(c, now);
    _logProposal(c, now);
    await referralRepo.saveCase(c);
    await _emitCases(emit);
  }

  Future<void> _onSend(SendCaseEvent event,Emitter<ReferralStates> emit)async{
    ReferralCase? c = _find(event.caseId);
    if(c == null || c.proposal == null){ return; }
    DateTime now = DateTime.now();
    int busy = 0;
    for(ReferralCase o in referralRepo.cases){
      if(o.ambulanceId != null && o.isOpen){busy++;}
    }
    c.ambulanceId = _d.ambulances[busy % _d.ambulances.length].id;
    String amb = _d.ambulances.firstWhere((a) => a.id == c.ambulanceId).name;
    c.sentAt = now;
    c.log(now, "Nurse ${_d.phc.nurse}", "SENT", "SEND pressed. $amb dispatched to ${_d.phc.name} at once.");
    Proposal p = c.proposal!;
    if(p.proposed != null){
      c.status = CaseStatus.sent;
      c.primaryId = p.proposed!.facility.id;
      c.backupId = p.backup?.facility.id;
      c.tried.add(c.primaryId!);
      c.log(now, "System", "INCOMING", "INCOMING sent to ${_name(c.primaryId)} (first choice).");
      if(c.backupId != null){
        c.tried.add(c.backupId!);
        c.log(now, "System", "INCOMING", "INCOMING sent to ${_name(c.backupId)} (BACKUP).");
      }
    }
    else if(p.fallback != null){
      _escalate(c, now, p.fallback!);
    }
    c.deadline = now.add(replyWindow);
    c.stage = "reply";
    await referralRepo.saveCase(c);
    await _emitCases(emit);
  }

  void _escalate(ReferralCase c,DateTime now,FacilityStatus fb){
    c.status = CaseStatus.escalated;
    c.primaryId = fb.facility.id;
    c.backupId = null;
    c.backupHeld = false;
    c.tried.add(fb.facility.id);
    c.deadline = now.add(replyWindow);
    c.stage = "reply";
    c.log(now, "System", "ESCALATED", "Nobody ready. ${fb.facility.name} asked as fallback; it must say yes too.");
    c.log(now, "System", "DISTRICT", "District officer alerted: case ${c.id} (no patient name).");
  }

  Future<void> _onReply(HospitalReplyEvent event,Emitter<ReferralStates> emit)async{
    ReferralCase? c = _find(event.caseId);
    if(c == null || !c.asks(event.facilityId)){ return; }
    DateTime now = DateTime.now();
    String txt = event.reply == 1 ? "1 All ready" : event.reply == 2 ? "2 Ready in ${event.minutes} min" : "3 Not available";
    c.log(now, _name(event.facilityId), "REPLY", "${_name(event.facilityId)} replied: $txt.");
    if(c.status == CaseStatus.escalated){
      if(event.reply != 3){ _confirm(c, event.facilityId, event.minutes, now); }
      else{
        c.deadline = null;
        c.stage = "district";
        c.log(now, "System", "DISTRICT", "Fallback said no. District officer and doctors decide now (case ${c.id}).");
      }
    }
    else if(event.facilityId == c.primaryId){
      if(event.reply != 3){ _confirm(c, event.facilityId, event.minutes, now); }
      else{ _primaryFailed(c, now); }
    }
    else if(event.facilityId == c.backupId){
      if(event.reply != 3){
        c.backupHeld = true;
        c.backupMinutes = event.minutes;
        c.log(now, "System", "HELD", "${_name(c.backupId)} is ready and held. ${_name(c.primaryId)} is nearer and keeps priority.");
      }
      else{
        c.backupId = null;
        c.backupHeld = false;
        _askNewBackup(c, now);
      }
    }
    await referralRepo.saveCase(c);
    await _emitCases(emit);
  }

  void _confirm(ReferralCase c,String facilityId,int? minutes,DateTime now){
    if(c.backupId != null && c.backupId != facilityId){
      c.log(now, "System", "CANCELLED", "BACKUP alert to ${_name(c.backupId)} cancelled.");
    }
    c.primaryId = facilityId;
    c.backupId = null;
    c.status = CaseStatus.confirmed;
    c.confirmedId = facilityId;
    c.readyInMin = minutes;
    c.confirmedAt = now;
    c.deadline = null;
    c.stage = "";
    c.log(now, "System", "CONFIRMED", "${_name(facilityId)} confirmed${minutes != null ? ", ready in $minutes min" : ": ALL READY"}.");
    if(c.emergency.needsBlood && c.patient.bloodGroup != null){
      c.log(now, "Blood bank", "BLOOD", "${c.patient.bloodGroup} for ${_name(facilityId)}. Arranged under JSSK. Hold one unit for 60 min. Do not ask the family for blood.");
    }
    c.log(now, "System", "FAMILY", "Family told: ${_name(facilityId)}, about ${RoutingEngine.eta(_d.facility(facilityId).km)} minutes. Bring the MCP card and Aadhaar.");
    c.log(now, "System", "DOCTOR", "Doctor on call got a facts-only summary (expires in 2 hours).");
  }

  void _askNewBackup(ReferralCase c,DateTime now){
    FacilityStatus? nb = _next(c, now);
    if(nb == null){return;}
    c.backupId = nb.facility.id;
    c.tried.add(nb.facility.id);
    c.log(now, "System", "INCOMING", "INCOMING sent to ${nb.facility.name} (BACKUP).");
  }

  void _primaryFailed(ReferralCase c,DateTime now){
    if(c.backupId != null){
      c.primaryId = c.backupId;
      c.backupId = null;
      c.rerouted = true;
      c.log(now, "System", "REROUTE", "${_name(c.primaryId)} is now first choice. Driver and EMT got the new route.");
      if(c.backupHeld){
        _confirm(c, c.primaryId!, c.backupMinutes, now);
        return;
      }
      c.deadline = now.add(replyWindow);
      c.stage = "reply";
      _askNewBackup(c, now);
      return;
    }
    FacilityStatus? nb = _next(c, now);
    if(nb != null){
      c.primaryId = nb.facility.id;
      c.tried.add(nb.facility.id);
      c.rerouted = true;
      c.deadline = now.add(replyWindow);
      c.stage = "reply";
      c.log(now, "System", "REROUTE", "Moving to the next ready hospital: ${nb.facility.name}. New 2:00 timer.");
      _askNewBackup(c, now);
      return;
    }
    FacilityStatus? fb = RoutingEngine.fallback(_d.facilities, _d.checkins, _d.fullAt, c.emergency, c.patient.bloodGroup, now);
    if(fb != null){
      c.rerouted = true;
      _escalate(c, now, fb);
    }
  }

  Future<void> _onTick(TickEvent event,Emitter<ReferralStates> emit)async{
    if(districtRepo.data == null){return;}
    DateTime now = DateTime.now();
    bool anyWaiting = false;
    for(ReferralCase c in referralRepo.cases){
      if(!c.isWaiting || c.deadline == null){continue;}
      anyWaiting = true;
      if(now.isBefore(c.deadline!)){continue;}
      if(c.stage == "reply"){
        c.stage = "call";
        c.deadline = now.add(callWait);
        c.log(now, "System", "CALL", "No reply from ${_name(c.primaryId)} in 2:00. Automatic call and URGENT alert to the labour-room phone.");
      }
      else if(c.stage == "call"){
        c.log(now, "System", "TIMEOUT", "Still no answer from ${_name(c.primaryId)}. Moving on.");
        if(c.status == CaseStatus.escalated){
          c.deadline = null;
          c.stage = "district";
          c.log(now, "System", "DISTRICT", "District officer alerted again: case ${c.id}.");
        }
        else{
          _primaryFailed(c, now);
        }
      }
    }
    if(anyWaiting){ await _emitCases(emit); }
  }

  Future<void> _onSkip(SkipWaitEvent event,Emitter<ReferralStates> emit)async{
    ReferralCase? c = _find(event.caseId);
    if(c == null || c.deadline == null){ return; }
    c.deadline = DateTime.now();
    add(TickEvent());
  }

  Future<void> _onTeam(TeamReadyEvent event,Emitter<ReferralStates> emit)async{
    ReferralCase? c = _find(event.caseId);
    if(c == null || c.status != CaseStatus.confirmed){ return; }
    c.status = CaseStatus.teamReady;
    c.log(DateTime.now(), _name(c.confirmedId), "TEAM_READY", "Team is at the door at ${_name(c.confirmedId)}.");
    await referralRepo.saveCase(c);
    await _emitCases(emit);
  }

  Future<void> _onClose(CloseCaseEvent event,Emitter<ReferralStates> emit)async{
    ReferralCase? c = _find(event.caseId);
    if(c == null){ return; }
    DateTime now = DateTime.now();
    if(event.arrival == 2){
      c.status = CaseStatus.notArrived;
      c.log(now, "Nurse ${_d.phc.nurse}", "NOT_ARRIVED", "She did not arrive. Blood bank: RELEASE the held unit.");
    }
    else if(event.arrival == 3){
      c.status = CaseStatus.transferred;
      c.log(now, "Nurse ${_d.phc.nurse}", "TRANSFERRED", "She was transferred elsewhere.");
    }
    else{
      c.log(now, "Nurse ${_d.phc.nurse}", "ARRIVED", "Arrived at ${_name(c.confirmedId)}.${c.emergency.needsBlood ? " Blood bank: ISSUE the held unit." : ""}");
      if(event.everythingReady == false){
        c.readyOnArrival = "no";
        c.log(now, "System", "MISMATCH", "Not ready on arrival: ${event.missingItem ?? "item not given"}. District gets a mismatch alert.");
      }
      else{
        c.readyOnArrival = "yes";
        c.log(now, "Nurse ${_d.phc.nurse}", "READY_OK", "Everything was ready on arrival.");
      }
      c.outcome = event.outcome;
      c.status = CaseStatus.closed;
      c.log(now, "Nurse ${_d.phc.nurse}", "CLOSED", "Outcome: ${event.outcome ?? "not given"}. Loop closed.");
    }
    await referralRepo.saveCase(c);
    await _emitCases(emit);
  }

  Future<void> _onDischarge(DischargeEvent event,Emitter<ReferralStates> emit)async{
    ReferralCase? c = _find(event.caseId);
    if(c == null){ return; }
    DateTime now = DateTime.now();
    c.status = CaseStatus.discharged;
    c.log(now, _name(c.confirmedId), "DISCHARGED", "Discharged from ${_name(c.confirmedId)}.");
    c.log(now, "System", "ASHA", "ASHA and PHC: home visits on day 3, 7 and 42. Update the MCP card.");
    await referralRepo.saveCase(c);
    await _emitCases(emit);
  }

  Future<void> _onFeedback(FeedbackEvent event,Emitter<ReferralStates> emit)async{
    ReferralCase? c = _find(event.caseId);
    if(c == null){ return; }
    c.feedback = event.answer;
    c.log(DateTime.now(), _name(c.confirmedId), "FEEDBACK", "Hospital feedback: ${event.answer}.");
    await referralRepo.saveCase(c);
    await _emitCases(emit);
  }
}
