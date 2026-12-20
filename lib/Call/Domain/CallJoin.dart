import 'package:matri_kavach/Call/Domain/CallSession.dart';

class CallJoin {
  CallSession call;
  String appId;
  String? token;
  int uid;

  CallJoin({required this.call,required this.appId,required this.token,required this.uid});

  factory CallJoin.fromJson(Map<String, dynamic> json){
    return CallJoin(
      call: CallSession.fromJson(json["call"]),
      appId: json["appId"],
      token: json["token"],
      uid: json["uid"],
    );
  }
}
