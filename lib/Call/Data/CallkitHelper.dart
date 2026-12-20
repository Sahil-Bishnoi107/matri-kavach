import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';

// native incoming-call screen (works over the lock screen); callkit wants a uuid, so the server call id is packed into one
class CallkitHelper {
  static String uuidFor(int callId) => "00000000-0000-4000-8000-${callId.toString().padLeft(12, "0")}";

  static int? callIdFrom(CallKitParams params){
    return int.tryParse("${params.extra?["callId"]}");
  }

  static String? partyFrom(CallKitParams params){
    return params.extra?["party"];
  }

  static Future<void> showIncoming({required int callId,required String callerName,required String party})async{
    CallKitParams params = CallKitParams(
      id: uuidFor(callId),
      nameCaller: callerName,
      appName: "Kavach for mothers",
      handle: "Voice call",
      type: 0,
      duration: 40000,
      extra: {"callId": callId,"party": party},
      missedCallNotification: const NotificationParams(showNotification: true,isShowCallback: false,subtitle: "Missed call"),
      android: const AndroidParams(
        isCustomNotification: true,
        isShowLogo: false,
        ringtonePath: "system_ringtone_default",
        backgroundColor: "#2E3790",
        actionColor: "#15803D",
        textColor: "#FFFFFF",
        incomingCallNotificationChannelName: "Incoming calls",
        missedCallNotificationChannelName: "Missed calls",
        isShowFullLockedScreen: true,
        textAccept: "Answer",
        textDecline: "Decline",
      ),
    );
    await FlutterCallkitIncoming.showCallkitIncoming(params);
  }

  static Future<void> end(int callId)async{
    await FlutterCallkitIncoming.endCall(uuidFor(callId));
  }

  // data pushes from the backend: incoming_call / call_ended
  static Future<void> handlePush(Map<String, dynamic> data)async{
    int? callId = int.tryParse("${data["callId"]}");
    if(callId == null){return;}
    if(data["type"] == "incoming_call"){
      await showIncoming(callId: callId,callerName: data["callerName"] ?? "Someone",party: data["party"] ?? "");
    }
    else if(data["type"] == "call_ended"){
      await end(callId);
    }
  }
}
