import 'dart:async';

import 'package:matri_kavach/Networking/Url.dart';
import 'package:signalr_netcore/ihub_protocol.dart';
import 'package:signalr_netcore/signalr_client.dart';

// one SignalR connection for the whole app: tells this phone about incoming, accepted, declined and ended calls
class CallHubClient {
  HubConnection? _hub;

  final StreamController<Map<String, dynamic>> incomingCall = StreamController.broadcast();
  final StreamController<Map<String, dynamic>> callAccepted = StreamController.broadcast();
  final StreamController<Map<String, dynamic>> callDeclined = StreamController.broadcast();
  final StreamController<Map<String, dynamic>> callEnded = StreamController.broadcast();
  // fires after (re)connecting so the bloc can catch up on what it missed
  final StreamController<void> connected = StreamController.broadcast();

  bool get isConnected => _hub?.state == HubConnectionState.Connected;

  Future<void> connect(String party)async{
    if(_hub != null && _hub!.state != HubConnectionState.Disconnected){return;}
    String root = apiUrl.replaceFirst(RegExp(r"/api/?$"), "");
    String url = "$root/hubs/calls?party=${Uri.encodeQueryComponent(party)}";
    MessageHeaders headers = MessageHeaders();
    if(useDevTunnel){headers.setHeaderValue("ngrok-skip-browser-warning", "true");}
    _hub = HubConnectionBuilder()
        .withUrl(url,options: HttpConnectionOptions(headers: headers))
        .withAutomaticReconnect()
        .build();
    _listen("IncomingCall", incomingCall);
    _listen("CallAccepted", callAccepted);
    _listen("CallDeclined", callDeclined);
    _listen("CallEnded", callEnded);
    _hub!.onreconnected(({connectionId}) {
      print("HUB reconnected");
      connected.add(null);
    });
    _hub!.onclose(({error}) => print("HUB closed : $error"));

    try{
      print("HUB connecting as $party to $url");
      await _hub!.start();
      print("HUB connected as $party");
      connected.add(null);
    }
    catch(e){
      print("Exception occured while connecting to hub : $e");
      _hub = null;
    }
  }

  Future<void> disconnect()async{
    // forget it first: if a new connect() comes while stop() is still running, it must build a new connection
    HubConnection? hub = _hub;
    _hub = null;
    try{
      await hub?.stop();
      print("HUB disconnected");
    }
    catch(e){
      print("Exception occured while stopping hub : $e");
    }
  }

  void _listen(String name, StreamController<Map<String, dynamic>> controller){
    _hub!.on(name, (args) {
      print("HUB event $name : ${args?.isNotEmpty == true ? args![0] : ""}");
      if(args == null || args.isEmpty || args[0] is! Map){return;}
      controller.add(Map<String, dynamic>.from(args[0] as Map));
    });
  }
}
