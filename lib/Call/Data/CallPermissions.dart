import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:permission_handler/permission_handler.dart';

// everything calls need, asked once when the app opens (never in the middle of answering a call)
Future<void> askCallPermissions()async{
  try{
    if(!await Permission.microphone.isGranted){await Permission.microphone.request();}
    if(!await Permission.notification.isGranted){await Permission.notification.request();}
    if(!await FlutterCallkitIncoming.canUseFullScreenIntent()){await FlutterCallkitIncoming.requestFullIntentPermission();}
  }
  catch(e){
    print("Exception occured while asking permissions : $e");
  }
}
