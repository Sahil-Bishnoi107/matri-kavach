import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/Helpers/ApiResponse.dart';
import 'package:matri_kavach/Helpers/ServerClock.dart';
import 'package:matri_kavach/District/Data/DistrictRepo.dart';
import 'package:matri_kavach/Referral/Data/ReferralRepo.dart';
import 'package:matri_kavach/Referral/Domain/ReferralCase.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralEvents.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralStates.dart';

// Every rule (routing, timers, backup, timeline) runs on the server. This bloc sends the nurse's and labour room's taps and shows what comes back.
class ReferralBloc extends Bloc<ReferralEvents, ReferralStates>{
  final ReferralRepo referralRepo;
  final DistrictRepo districtRepo;
  // while a hospital is being asked the phone checks every 2 s, otherwise every 6 s
  static const int pollWaiting = 2;
  static const int pollIdle = 6;
  Timer? ticker;
  String? lastCreatedId;
  List<ReferralCase> cases = [];
  int ticks = 0;
  bool polling = false;
  // bumped by every write, so a list fetched before the write cannot overwrite the result after it
  int writes = 0;

  ReferralBloc(this.referralRepo,this.districtRepo) : super(InitialReferralState()){
    on<LoadCasesEvent>(_onLoad);
    on<CreateCaseEvent>(_onCreate);
    on<ChangeProposalEvent>(_onChange);
    on<SendCaseEvent>(_onSend);
    on<HospitalReplyEvent>(_onReply);
    on<TickEvent>(_onTick);
    on<CancelCaseEvent>(_onCancel);
    on<ChooseHospitalEvent>(_onChoose);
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

  Future<void> _emitCases(Emitter<ReferralStates> emit)async{
    var res = await referralRepo.getCases();
    if(res.statusCode != 200){ emit(ErrorReferralState()); return; }
    cases = res.data;
    emit(LoadedReferralState(cases: cases,lastCreatedId: lastCreatedId,now: ServerClock.now()));
  }

  // only a 200 from the server counts as done; anything else keeps the screen as it was and says so
  Future<void> _afterWrite(ApiResponse res,String caseId,String action,Emitter<ReferralStates> emit)async{
    writes++;
    if(res.statusCode != 200){
      emit(ActionFailedReferralState(cases: cases,lastCreatedId: lastCreatedId,now: ServerClock.now(),caseId: caseId,action: action));
      return;
    }
    var cres = await referralRepo.getCases();
    if(cres.statusCode == 200){cases = cres.data;}
    emit(ActionDoneReferralState(cases: cases,lastCreatedId: lastCreatedId,now: ServerClock.now(),caseId: caseId,action: action));
  }

  Future<void> _onLoad(LoadCasesEvent event,Emitter<ReferralStates> emit)async{
    var res = await districtRepo.loadDistrict();
    if(res.statusCode != 200){ emit(ErrorReferralState()); return; }
    await _emitCases(emit);
  }

  Future<void> _onCreate(CreateCaseEvent event,Emitter<ReferralStates> emit)async{
    var res = await referralRepo.createCase(event.emergencyId, event.patient);
    if(res.statusCode != 200){ emit(ErrorReferralState()); return; }
    ReferralCase c = res.data;
    lastCreatedId = c.id;
    await _emitCases(emit);
  }

  Future<void> _onChange(ChangeProposalEvent event,Emitter<ReferralStates> emit)async{
    await referralRepo.changeProposal(event.caseId);
    await _emitCases(emit);
  }

  Future<void> _onSend(SendCaseEvent event,Emitter<ReferralStates> emit)async{
    var res = await referralRepo.sendCase(event.caseId);
    await _afterWrite(res, event.caseId, "send", emit);
  }

  Future<void> _onReply(HospitalReplyEvent event,Emitter<ReferralStates> emit)async{
    var res = await referralRepo.hospitalReply(event.caseId, event.facilityId, event.reply, event.minutes);
    await _afterWrite(res, event.caseId, "reply", emit);
  }

  // every second the countdowns move; every few seconds the phone asks the server what changed (other phones, timeouts)
  Future<void> _onTick(TickEvent event,Emitter<ReferralStates> emit)async{
    ticks++;
    if(districtRepo.data == null){
      var dres = await districtRepo.loadDistrict();
      if(dres.statusCode != 200){return;}
    }
    bool waiting = cases.any((c) => c.isWaiting);
    if(ticks % (waiting ? pollWaiting : pollIdle) == 0 && !polling){
      polling = true;
      int before = writes;
      var res = await referralRepo.getCases();
      polling = false;
      if(res.statusCode == 200 && before == writes){
        cases = res.data;
        emit(LoadedReferralState(cases: cases,lastCreatedId: lastCreatedId,now: ServerClock.now()));
        return;
      }
    }
    if(state is LoadedReferralState && cases.any((c) => c.isWaiting && c.deadline != null)){
      emit(LoadedReferralState(cases: cases,lastCreatedId: lastCreatedId,now: ServerClock.now()));
    }
  }

  Future<void> _onCancel(CancelCaseEvent event,Emitter<ReferralStates> emit)async{
    var res = await referralRepo.cancelCase(event.caseId);
    await _afterWrite(res, event.caseId, "cancel", emit);
  }

  Future<void> _onChoose(ChooseHospitalEvent event,Emitter<ReferralStates> emit)async{
    var res = await referralRepo.chooseHospital(event.caseId, event.facilityId);
    await _afterWrite(res, event.caseId, "choose", emit);
  }

  Future<void> _onTeam(TeamReadyEvent event,Emitter<ReferralStates> emit)async{
    var res = await referralRepo.teamReady(event.caseId);
    await _afterWrite(res, event.caseId, "team", emit);
  }

  Future<void> _onClose(CloseCaseEvent event,Emitter<ReferralStates> emit)async{
    var res = await referralRepo.closeCase(event.caseId, event.arrival, event.everythingReady, event.missingItem, event.outcome);
    await _afterWrite(res, event.caseId, "close", emit);
  }

  Future<void> _onDischarge(DischargeEvent event,Emitter<ReferralStates> emit)async{
    var res = await referralRepo.discharge(event.caseId);
    await _afterWrite(res, event.caseId, "discharge", emit);
  }

  Future<void> _onFeedback(FeedbackEvent event,Emitter<ReferralStates> emit)async{
    var res = await referralRepo.feedback(event.caseId, event.answer);
    await _afterWrite(res, event.caseId, "feedback", emit);
  }
}
