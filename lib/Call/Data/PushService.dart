import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:matri_kavach/Call/Data/CallkitHelper.dart';
import 'package:matri_kavach/Networking/CallHubClient.dart';

// runs in its own isolate when the app is in background or killed
@pragma("vm:entry-point")
Future<void> firebaseBackgroundHandler(RemoteMessage message)async{
  await Firebase.initializeApp();
  await CallkitHelper.handlePush(message.data);
}

class PushService {
  final Dio dio;
  PushService(this.dio);

  bool enabled = false;
  String? _token;
  String? _party;
  bool _listeningRefresh = false;

  Future<void> init()async{
    try{
      await Firebase.initializeApp();
      enabled = true;
    }
    catch(e){
      print("Firebase not configured, push is disabled : $e");
      return;
    }
    FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
  }

  // with the app open the hub already delivers the call; push only matters if the hub is down
  void listenForeground(CallHubClient hub){
    if(!enabled){return;}
    FirebaseMessaging.onMessage.listen((message) {
      if(hub.isConnected){return;}
      CallkitHelper.handlePush(message.data);
    });
  }

  // this phone is now "party": calls for it ring here even when the app is closed
  Future<void> registerDevice(String party)async{
    if(!enabled){return;}
    _party = party;
    try{
      _token = await FirebaseMessaging.instance.getToken();
      if(_token != null){await dio.post("/devices",data: {"party": party,"token": _token});}
      if(!_listeningRefresh){
        _listeningRefresh = true;
        FirebaseMessaging.instance.onTokenRefresh.listen((t) {
          _token = t;
          if(_party != null){dio.post("/devices",data: {"party": _party,"token": t});}
        });
      }
    }
    catch(e){
      print("Exception occured while registering device : $e");
    }
  }
}
