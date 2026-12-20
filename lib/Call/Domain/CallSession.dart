class CallSession {
  int id;
  String callerParty;
  String callerName;
  String calleeParty;
  String calleeName;
  String? caseId;
  String status;
  String channel;

  CallSession({required this.id,required this.callerParty,required this.callerName,required this.calleeParty,required this.calleeName,required this.caseId,required this.status,required this.channel});

  factory CallSession.fromJson(Map<String, dynamic> json){
    return CallSession(
      id: json["id"],
      callerParty: json["callerParty"],
      callerName: json["callerName"],
      calleeParty: json["calleeParty"],
      calleeName: json["calleeName"],
      caseId: json["caseId"],
      status: json["status"],
      channel: json["channel"],
    );
  }

  String otherName(String myParty){
    return callerParty == myParty ? calleeName : callerName;
  }
}
