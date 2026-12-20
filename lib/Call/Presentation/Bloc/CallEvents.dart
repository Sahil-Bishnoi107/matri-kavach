class CallEvents {}

// a role page opened: this phone is now that party (connect to the hub, ask for the microphone, close calls left open)
class RegisterPartyEvent extends CallEvents{
  String party;
  RegisterPartyEvent({required this.party});
}
class UnregisterPartyEvent extends CallEvents{}
class AppResumedEvent extends CallEvents{}

// app just started: a call may have been answered on the native screen while it was closed
class CheckAnsweredCallEvent extends CallEvents{}

class StartCallEvent extends CallEvents{
  String to;
  String? caseId;
  StartCallEvent({required this.to,this.caseId});
}
// from the in-app screen the call comes from the state; from the native call screen the ids come with the event
class AcceptCallEvent extends CallEvents{
  int? callId;
  String? party;
  String? name;
  AcceptCallEvent({this.callId,this.party,this.name});
}
class DeclineCallEvent extends CallEvents{
  int? callId;
  String? party;
  DeclineCallEvent({this.callId,this.party});
}
class EndCallEvent extends CallEvents{}
class ToggleMuteEvent extends CallEvents{}
class ToggleSpeakerEvent extends CallEvents{}
class SyncCallEvent extends CallEvents{}
class ResetCallEvent extends CallEvents{}

class IncomingCallEvent extends CallEvents{
  Map<String, dynamic> call;
  IncomingCallEvent({required this.call});
}
class RemoteAcceptedEvent extends CallEvents{
  int callId;
  RemoteAcceptedEvent({required this.callId});
}
class RemoteEndedEvent extends CallEvents{
  int callId;
  String status;
  RemoteEndedEvent({required this.callId,required this.status});
}
class RemoteUserJoinedEvent extends CallEvents{
  int uid;
  RemoteUserJoinedEvent({required this.uid});
}
class RemoteUserLeftEvent extends CallEvents{
  int uid;
  RemoteUserLeftEvent({required this.uid});
}
