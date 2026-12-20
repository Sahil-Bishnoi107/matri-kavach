import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:matri_kavach/Call/Domain/CallJoin.dart';

// thin wrapper so the bloc never touches the Agora SDK directly
class AgoraEngine {
  RtcEngine? engine;
  String? lastError;
  String step = ""; // last join step started, so a hang shows where it stopped

  void Function(int uid)? onRemoteJoined;
  void Function(int uid)? onRemoteLeft;

  Future<bool> join(CallJoin join)async{
    lastError = null;
    if(!RegExp(r"^[0-9a-fA-F]{32}$").hasMatch(join.appId)){
      lastError = "Agora App ID on the server is invalid";
      print("Agora App ID from server is not 32 hex characters (length ${join.appId.length})");
      return false;
    }
    try{
      _step("releasing previous engine");
      await leave();
      _step("creating engine");
      RtcEngine e = createAgoraRtcEngine();
      // keep it right away so a failed start still gets released; an engine left half-initialized makes every later call fail
      engine = e;
      _step("initializing engine");
      await e.initialize(RtcEngineContext(appId: join.appId,channelProfile: ChannelProfileType.channelProfileCommunication));
      e.registerEventHandler(RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) => print("Agora joined ${connection.channelId} as ${connection.localUid}"),
        onConnectionStateChanged: (connection, state, reason) => print("Agora connection $state ($reason)"),
        onUserJoined: (connection, remoteUid, elapsed) {
          print("Agora remote user $remoteUid joined");
          onRemoteJoined?.call(remoteUid);
        },
        onUserOffline: (connection, remoteUid, reason) {
          print("Agora remote user $remoteUid left ($reason)");
          onRemoteLeft?.call(remoteUid);
        },
        onRemoteAudioStateChanged: (connection, remoteUid, state, reason, elapsed) => print("Agora remote audio $remoteUid $state ($reason)"),
        onLocalAudioStateChanged: (connection, state, reason) => print("Agora local audio $state ($reason)"),
        onError: (err, msg) => print("Agora error : $err $msg"),
      ));
      _step("enabling audio");
      await e.enableAudio();
      _step("setting audio route");
      await e.setDefaultAudioRouteToSpeakerphone(false);
      _step("joining channel ${join.call.channel} as ${join.uid} (token ${join.token == null ? "none" : "set"})");
      await e.joinChannel(
        token: join.token ?? "",
        channelId: join.call.channel,
        uid: join.uid,
        options: const ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          channelProfile: ChannelProfileType.channelProfileCommunication,
          publishMicrophoneTrack: true,
          autoSubscribeAudio: true,
        ),
      );
      _step("join requested");
      return true;
    }
    catch(e){
      print("Exception occured while joining call : $e");
      lastError = "Agora error: $e";
      await leave();
      return false;
    }
  }

  Future<void> leave()async{
    RtcEngine? e = engine;
    engine = null;
    if(e == null){return;}
    try{
      await e.leaveChannel();
    }
    catch(err){
      print("Exception occured while leaving channel : $err");
    }
    // release even if leaveChannel failed (engine never initialized), otherwise the next call reuses a dead engine
    try{
      await e.release();
    }
    catch(err){
      print("Exception occured while releasing engine : $err");
    }
  }

  void _step(String s){
    step = s;
    print("Agora step: $s");
  }

  Future<void> setMuted(bool muted)async => engine?.muteLocalAudioStream(muted);
  Future<void> setSpeaker(bool on)async => engine?.setEnableSpeakerphone(on);
}
