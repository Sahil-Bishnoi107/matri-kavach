import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:matri_kavach/Call/Data/AgoraEngine.dart';
import 'package:matri_kavach/Call/Data/CallRepo.dart';
import 'package:matri_kavach/Call/Data/CallkitHelper.dart';
import 'package:matri_kavach/Call/Data/PushService.dart';
import 'package:matri_kavach/Call/Domain/CallJoin.dart';
import 'package:matri_kavach/Call/Domain/CallSession.dart';
import 'package:matri_kavach/Call/Presentation/Bloc/CallEvents.dart';
import 'package:matri_kavach/Call/Presentation/Bloc/CallStates.dart';
import 'package:matri_kavach/Networking/CallHubClient.dart';
import 'package:permission_handler/permission_handler.dart';

class CallBloc extends Bloc<CallEvents, CallStates>{
  final CallRepo callRepo;
  final CallHubClient hub;
  final AgoraEngine agora;
  final PushService push;

  final List<StreamSubscription> _subs = [];
  String? party; // who this phone is: "nurse", "driver" or "labour:<facilityId>"
  int? _callId; // call this phone is busy with (ringing in or out, connecting or active)
  Timer? _syncTimer;
  bool _starting = false;

  CallBloc(this.callRepo,this.hub,this.agora,this.push) : super(InitialCallState()){
    on<RegisterPartyEvent>(_onRegister);
    on<UnregisterPartyEvent>(_onUnregister);
    on<AppResumedEvent>(_onResumed);
    on<CheckAnsweredCallEvent>((event, emit) async { await _answerPendingNativeCall(); },);
    on<StartCallEvent>(_onStart);
    on<AcceptCallEvent>(_onAccept);
    on<DeclineCallEvent>(_onDecline);
    on<EndCallEvent>(_onEnd);
    on<ToggleMuteEvent>(_onToggleMute);
    on<ToggleSpeakerEvent>(_onToggleSpeaker);
    on<SyncCallEvent>(_onSync);
    on<ResetCallEvent>((event, emit) { if(_callId == null){emit(InitialCallState());} },);
    on<IncomingCallEvent>(_onIncoming);
    on<RemoteAcceptedEvent>(_onRemoteAccepted);
    on<RemoteEndedEvent>(_onRemoteEnded);
    on<RemoteUserJoinedEvent>(_onRemoteJoined);
    on<RemoteUserLeftEvent>(_onRemoteLeft);

    agora.onRemoteJoined = (uid) => add(RemoteUserJoinedEvent(uid: uid));
    agora.onRemoteLeft = (uid) => add(RemoteUserLeftEvent(uid: uid));

    _subs.add(hub.incomingCall.stream.listen((data) => add(IncomingCallEvent(call: data))));
    _subs.add(hub.callAccepted.stream.listen((data) => add(RemoteAcceptedEvent(callId: data["id"]))));
    _subs.add(hub.callDeclined.stream.listen((data) => add(RemoteEndedEvent(callId: data["id"],status: data["status"]))));
    _subs.add(hub.callEnded.stream.listen((data) => add(RemoteEndedEvent(callId: data["id"],status: data["status"]))));
    _subs.add(hub.connected.stream.listen((_) => add(SyncCallEvent())));
    _subs.add(FlutterCallkitIncoming.onEvent.listen(_onCallkitEvent));
    push.listenForeground(hub);

    // backup for a missed hub event: while a call is on, ask the server every few seconds if it is still on
    _syncTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if(_callId != null){add(SyncCallEvent());}
    });
  }

  // buttons on the native call screen (also used when the app was closed and the call was answered from the lock screen)
  void _onCallkitEvent(CallEvent? event){
    if(event is CallEventActionCallAccept){
      int? id = CallkitHelper.callIdFrom(event.callKitParams);
      if(id != null){add(AcceptCallEvent(callId: id,party: CallkitHelper.partyFrom(event.callKitParams),name: event.callKitParams.nameCaller));}
    }
    else if(event is CallEventActionCallDecline){
      int? id = CallkitHelper.callIdFrom(event.callKitParams);
      if(id != null){add(DeclineCallEvent(callId: id,party: CallkitHelper.partyFrom(event.callKitParams)));}
    }
    else if(event is CallEventActionCallEnded){
      int? id = CallkitHelper.callIdFrom(event.callKitParams);
      if(id != null && id == _callId){add(EndCallEvent());}
    }
  }

  Future<void> _onRegister(RegisterPartyEvent event, Emitter<CallStates> emit)async{
    party = event.party;
    await hub.connect(event.party);
    await push.registerDevice(event.party);
    if(_callId == null){await callRepo.endStaleCalls(event.party);}
  }

  Future<void> _onUnregister(UnregisterPartyEvent event, Emitter<CallStates> emit)async{
    if(_callId != null){return;}
    party = null;
    await hub.disconnect();
  }

  Future<void> _onResumed(AppResumedEvent event, Emitter<CallStates> emit)async{
    String? p = party;
    if(p == null){
      await _answerPendingNativeCall();
      return;
    }
    await hub.connect(p);
    add(SyncCallEvent());
    await _answerPendingNativeCall();
  }

  // the app was closed, the call was answered on the lock screen: pick it up once the app is running
  Future<void> _answerPendingNativeCall()async{
    try{
      List<dynamic> calls = await FlutterCallkitIncoming.activeCalls();
      print("Callkit active calls on start : $calls");
      for(var c in calls){
        CallKitParams params = c is CallKitParams ? c : CallKitParams.fromJson(Map<String, dynamic>.from(c as Map));
        int? id = CallkitHelper.callIdFrom(params);
        if(params.isAccepted != true || id == null || id == _callId){continue;}
        var res = await callRepo.getCall(CallkitHelper.partyFrom(params) ?? party ?? "", id);
        if(res.statusCode == 200 && (res.data as CallSession).status == "ringing"){
          add(AcceptCallEvent(callId: id,party: CallkitHelper.partyFrom(params),name: params.nameCaller));
        } else {
          await CallkitHelper.end(id);
        }
        return;
      }
    }
    catch(e){
      print("Exception occured while checking active calls : $e");
    }
  }

  Future<void> _onStart(StartCallEvent event, Emitter<CallStates> emit)async{
    String? me = party;
    // handlers run concurrently: a double tap must not start two calls
    if(me == null || _callId != null || _starting){return;}
    _starting = true;
    try{
      if(!await _askMicrophone()){
        emit(ErrorCallState(message: "Allow microphone access for Kavach for mothers in your phone settings to make calls"));
        return;
      }
      if(!hub.isConnected){await hub.connect(me);}
      var res = await callRepo.startCall(me, event.to, event.caseId);
      if(res.statusCode != 200){
        emit(ErrorCallState(message: res.error ?? "Could not start the call"));
        return;
      }
      CallJoin join = res.data;
      _callId = join.call.id;
      // show the ringing screen first, then join the channel
      emit(OutgoingCallState(join: join,remoteUid: null,muted: false,speaker: false));
      bool joined = await _joinAudio(join);
      if(!joined){
        await callRepo.endCall(me, join.call.id);
        await _finish(join.call.id);
        emit(ErrorCallState(message: "Could not connect the call\n${agora.lastError ?? ""}"));
      }
    }
    finally{
      _starting = false;
    }
  }

  Future<void> _onAccept(AcceptCallEvent event, Emitter<CallStates> emit)async{
    String? me = event.party ?? party;
    int? id = event.callId;
    String name = event.name ?? "";
    if(state is IncomingCallState){
      CallSession call = (state as IncomingCallState).call;
      id ??= call.id;
      if(name.isEmpty){name = call.callerName;}
    }
    if(id == null || me == null || state is ConnectingCallState || state is InCallState){return;}
    if(_callId != null && _callId != id){return;}
    party = me;
    _callId = id;
    emit(ConnectingCallState(callId: id,name: name));
    // the app may have been closed: make sure call events reach this phone again
    hub.connect(me);
    var res = await callRepo.acceptCall(me, id);
    if(res.statusCode != 200){
      await _finish(id);
      emit(EndedCallState(reason: "Call is no longer available"));
      return;
    }
    CallJoin join = res.data;
    // never show a permission dialog while answering (it can hang forever behind the call screen): only check it here
    bool mic = await Permission.microphone.isGranted.timeout(const Duration(seconds: 3), onTimeout: () => true);
    if(!mic){
      await callRepo.endCall(me, id);
      await _finish(id);
      emit(EndedCallState(reason: "Allow microphone access for Kavach for mothers in your phone settings, then try again"));
      return;
    }
    bool joined = await _joinAudio(join);
    if(!joined){
      await callRepo.endCall(me, id);
      await _finish(id);
      emit(EndedCallState(reason: "Could not connect the call\n${agora.lastError ?? ""}"));
      return;
    }
    emit(ActiveCallState(join: join,remoteUid: null,muted: false,speaker: false,connectedAt: DateTime.now()));
    FlutterCallkitIncoming.setCallConnected(CallkitHelper.uuidFor(id));
  }

  Future<void> _onDecline(DeclineCallEvent event, Emitter<CallStates> emit)async{
    String? me = event.party ?? party;
    int? id = event.callId;
    if(state is IncomingCallState){id ??= (state as IncomingCallState).call.id;}
    if(id == null || me == null){return;}
    if(_callId == id){
      await _finish(id);
      emit(EndedCallState(reason: "Call declined"));
    } else {
      await CallkitHelper.end(id);
    }
    await callRepo.declineCall(me, id);
  }
  Future<void> _onEnd(EndCallEvent event, Emitter<CallStates> emit)async{
    int? id = _callId;
    String? me = party;
    if(id == null || me == null){return;}
    await _finish(_callId);
    emit(EndedCallState(reason: "Call ended"));
    await callRepo.endCall(me, id);
  }

  Future<void> _onToggleMute(ToggleMuteEvent event, Emitter<CallStates> emit)async{
    if(state is! InCallState){return;}
    final st = state as InCallState;
    await agora.setMuted(!st.muted);
    emit(_copy(st, muted: !st.muted));
  }

  Future<void> _onToggleSpeaker(ToggleSpeakerEvent event, Emitter<CallStates> emit)async{
    if(state is! InCallState){return;}
    final st = state as InCallState;
    await agora.setSpeaker(!st.speaker);
    emit(_copy(st, speaker: !st.speaker));
  }

  Future<void> _onSync(SyncCallEvent event, Emitter<CallStates> emit)async{
    int? id = _callId;
    String? me = party;
    if(me == null){return;}
    if(id == null){
      // nothing is on here, but a call may be ringing that the hub event for was missed (app was in background)
      return;
    }
    var res = await callRepo.getCall(me, id);
    if(res.statusCode != 200){return;}
    CallSession call = res.data;
    if(call.status != "ringing" && call.status != "accepted"){add(RemoteEndedEvent(callId: id,status: call.status));}
    else if(call.status == "accepted" && state is OutgoingCallState){add(RemoteAcceptedEvent(callId: id));}
  }

  Future<void> _onIncoming(IncomingCallEvent event, Emitter<CallStates> emit)async{
    CallSession call = CallSession.fromJson(event.call);
    if(_callId != null){return;}
    _callId = call.id;
    emit(IncomingCallState(call: call));
  }

  Future<void> _onRemoteAccepted(RemoteAcceptedEvent event, Emitter<CallStates> emit)async{
    if(state is! OutgoingCallState || event.callId != _callId){return;}
    final st = state as OutgoingCallState;
    emit(ActiveCallState(join: st.join,remoteUid: st.remoteUid,muted: st.muted,speaker: st.speaker,connectedAt: DateTime.now()));
  }

  Future<void> _onRemoteEnded(RemoteEndedEvent event, Emitter<CallStates> emit)async{
    if(event.callId != _callId){return;}
    await _finish(_callId);
    emit(EndedCallState(reason: _reason(event.status)));
  }

  // the Agora uid of each side is fixed (1 = caller, 2 = callee); ignore anyone else who shows up in the channel
  bool _isOtherParty(int uid){
    if(state is! InCallState){return false;}
    final st = state as InCallState;
    return uid != st.join.uid && (uid == 1 || uid == 2);
  }

  Future<void> _onRemoteJoined(RemoteUserJoinedEvent event, Emitter<CallStates> emit)async{
    if(!_isOtherParty(event.uid)){return;}
    if(state is OutgoingCallState){
      // the other side is in the channel, so the call is up even if CallAccepted was missed
      final st = state as OutgoingCallState;
      emit(ActiveCallState(join: st.join,remoteUid: event.uid,muted: st.muted,speaker: st.speaker,connectedAt: DateTime.now()));
    }
    else if(state is ActiveCallState){
      final st = state as ActiveCallState;
      emit(ActiveCallState(join: st.join,remoteUid: event.uid,muted: st.muted,speaker: st.speaker,connectedAt: st.connectedAt));
    }
  }

  Future<void> _onRemoteLeft(RemoteUserLeftEvent event, Emitter<CallStates> emit)async{
    if(state is! ActiveCallState || !_isOtherParty(event.uid)){return;}
    add(EndCallEvent());
  }

  Future<bool> _joinAudio(CallJoin join)async{
    return agora.join(join).timeout(const Duration(seconds: 20), onTimeout: () {
      agora.lastError = "Timed out joining the call (stuck at: ${agora.step})";
      return false;
    });
  }

  InCallState _copy(InCallState st,{bool? muted,bool? speaker}){
    if(st is ActiveCallState){
      return ActiveCallState(join: st.join,remoteUid: st.remoteUid,muted: muted ?? st.muted,speaker: speaker ?? st.speaker,connectedAt: st.connectedAt);
    }
    return OutgoingCallState(join: st.join,remoteUid: st.remoteUid,muted: muted ?? st.muted,speaker: speaker ?? st.speaker);
  }

  Future<void> _finish(int? callId)async{
    _callId = null;
    await agora.leave();
    if(callId != null){await CallkitHelper.end(callId);}
  }

  // never request() during a call: a permission dialog left open behind the call screen blocks forever (handover note, problem 10).
  // The microphone is asked for on the splash screen; here it is only checked.
  Future<bool> _askMicrophone()async{
    return Permission.microphone.isGranted.timeout(const Duration(seconds: 3), onTimeout: () => true);
  }

  String _reason(String status){
    if(status == "declined"){return "Call declined";}
    if(status == "missed"){return "No answer";}
    if(status == "cancelled"){return "Call cancelled";}
    return "Call ended";
  }

  @override
  Future<void> close() {
    for(var s in _subs){s.cancel();}
    _syncTimer?.cancel();
    return super.close();
  }
}
