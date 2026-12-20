import 'package:matri_kavach/Call/Domain/CallJoin.dart';
import 'package:matri_kavach/Call/Domain/CallSession.dart';

class CallStates {}
class InitialCallState extends CallStates{}

// somebody is calling this phone
class IncomingCallState extends CallStates{
  CallSession call;
  IncomingCallState({required this.call});
}

// accepted on this phone, joining the audio channel
class ConnectingCallState extends CallStates{
  int callId;
  String name;
  ConnectingCallState({required this.callId,required this.name});
}

class InCallState extends CallStates{
  CallJoin join;
  int? remoteUid;
  bool muted;
  bool speaker;
  InCallState({required this.join,required this.remoteUid,required this.muted,required this.speaker});
}
// this phone called and the other side has not answered yet
class OutgoingCallState extends InCallState{
  OutgoingCallState({required super.join,required super.remoteUid,required super.muted,required super.speaker});
}
class ActiveCallState extends InCallState{
  DateTime connectedAt;
  ActiveCallState({required super.join,required super.remoteUid,required super.muted,required super.speaker,required this.connectedAt});
}

class EndedCallState extends CallStates{
  String reason;
  EndedCallState({required this.reason});
}
class ErrorCallState extends CallStates{
  String message;
  ErrorCallState({required this.message});
}
