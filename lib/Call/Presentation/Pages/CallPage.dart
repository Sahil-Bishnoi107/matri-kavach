import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/Call/Presentation/Bloc/CallBloc.dart';
import 'package:matri_kavach/Call/Presentation/Bloc/CallEvents.dart';
import 'package:matri_kavach/Call/Presentation/Bloc/CallStates.dart';
import 'package:matri_kavach/Call/Presentation/Widgets/CallTimer.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Language/Presentation/Widgets/LangSwitch.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';

class CallPage extends StatefulWidget {
  const CallPage({super.key});

  @override
  State<CallPage> createState() => _CallPageState();
}

class _CallPageState extends State<CallPage> {
  bool closing = false;
  Timer? ringer;
  String lastName = ""; // kept so the ended screen still says who the call was with
  DateTime? connectedAt;
  DateTime? endedAt;

  @override
  void initState() {
    super.initState();
    CallStates state = BlocProvider.of<CallBloc>(context).state;
    _remember(state);
    _syncRinger(state);
  }

  @override
  void dispose() {
    ringer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: BlocConsumer<CallBloc, CallStates>(
          listener: (context, state) {
            _remember(state);
            _syncRinger(state);
            if (state is EndedCallState || state is ErrorCallState || state is InitialCallState) {_close();}
          },
          builder: (context, state) {
            bool over = state is EndedCallState || state is ErrorCallState || state is InitialCallState;
            return SafeArea(
              child: Column(
                children: [
                  SizedBox(height: height*0.03,),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: width*0.05),
                    child: Row(
                      children: [
                        const SizedBox(width: 70,),
                        Expanded(child: Center(child: Text(tr(_label(state)),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF9096AD),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12),letterSpacing: 1.2),))),
                        const LangSwitch(),
                      ],
                    ),
                  ),
                  const Spacer(flex: 2,),
                  _avatar(height, context, state),
                  SizedBox(height: height*0.03,),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: width*0.08),
                    child: Text(tr(lastName),textAlign: TextAlign.center,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 24),height: 1.15),),
                  ),
                  SizedBox(height: height*0.01,),
                  _status(context, state),
                  if (over && connectedAt != null && endedAt != null) ...[
                    const SizedBox(height: 4,),
                    Text(trf("Lasted {0}", [_duration(endedAt!.difference(connectedAt!))]),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 14)),),
                  ],
                  const Spacer(flex: 3,),
                  if (over) Padding(padding: EdgeInsets.symmetric(horizontal: width*0.08),child: _toggleButton(context, "Close", Icons.close_rounded, false, _closeNow)),
                  if (!over) _controls(height, width, context, state, _onAccept, _onDecline, _onMute, _onSpeaker, _onEnd),
                  SizedBox(height: height*0.05,),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // buzz and beep while somebody is calling this phone
  void _syncRinger(CallStates state){
    if (state is IncomingCallState && ringer == null) {
      _ring();
      ringer = Timer.periodic(const Duration(milliseconds: 1800), (_) => _ring());
    } else if (state is! IncomingCallState) {
      ringer?.cancel();
      ringer = null;
    }
  }

  void _ring(){
    HapticFeedback.vibrate();
    SystemSound.play(SystemSoundType.alert);
  }

  void _remember(CallStates state){
    String myParty = BlocProvider.of<CallBloc>(context).party ?? "";
    String name = _name(state, myParty);
    if (name.isNotEmpty) {lastName = name;}
    if (state is ActiveCallState && state.remoteUid != null && connectedAt == null) {connectedAt = DateTime.now();}
    if ((state is EndedCallState || state is ErrorCallState) && endedAt == null) {endedAt = DateTime.now();}
  }

  // the ended screen stays 3 s so it can be read, or until Close is tapped
  void _close(){
    if (closing) {return;}
    closing = true;
    Future.delayed(const Duration(seconds: 3), _closeNow);
  }

  void _closeNow(){
    print("CALL UI closing call page");
    if (!mounted || !ModalRoute.of(context)!.isCurrent) {return;}
    BlocProvider.of<CallBloc>(context).add(ResetCallEvent());
    Navigator.pop(context);
  }

  void _onAccept() => BlocProvider.of<CallBloc>(context).add(AcceptCallEvent());
  void _onDecline() => BlocProvider.of<CallBloc>(context).add(DeclineCallEvent());
  void _onMute() => BlocProvider.of<CallBloc>(context).add(ToggleMuteEvent());
  void _onSpeaker() => BlocProvider.of<CallBloc>(context).add(ToggleSpeakerEvent());
  void _onEnd() => BlocProvider.of<CallBloc>(context).add(EndCallEvent());
}

String _name(CallStates state,String myParty){
  if (state is IncomingCallState) {return state.call.callerName;}
  if (state is ConnectingCallState) {return state.name;}
  if (state is InCallState) {return state.join.call.otherName(myParty);}
  return "";
}

String _label(CallStates state){
  if (state is IncomingCallState) {return "INCOMING CALL";}
  if (state is EndedCallState || state is ErrorCallState || state is InitialCallState) {return "CALL ENDED";}
  return "INTERNET CALL";
}

String _duration(Duration d){
  return "${d.inMinutes.toString().padLeft(2, "0")}:${(d.inSeconds % 60).toString().padLeft(2, "0")}";
}

// indigo phone while ringing or talking, red hang-up once it is over, amber when it could not connect
Widget _avatar(double height,BuildContext context,CallStates state){
  Color bg = const Color(0xFF2E3790).withValues(alpha: 0.1);
  Color fg = const Color(0xFF2E3790);
  IconData icon = Icons.call_rounded;
  if (state is EndedCallState || state is InitialCallState) {bg = const Color(0xFFFFE9E9); fg = const Color(0xFFC73E3E); icon = Icons.call_end_rounded;}
  if (state is ErrorCallState) {bg = const Color(0xFFFEF3C7); fg = const Color(0xFFB45309); icon = Icons.error_outline_rounded;}
  return CircleAvatar(radius: height*0.07,backgroundColor: bg,child: Icon(icon,color: fg,size: Responsive.icon(context, 40),),);
}

Widget _status(BuildContext context,CallStates state){
  TextStyle style = TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 16));
  TextStyle overStyle = TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFC73E3E),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 16));
  if (state is IncomingCallState) {return Text(tr("Incoming call"),style: style,);}
  if (state is ConnectingCallState) {return Text(tr("Connecting..."),style: style,);}
  if (state is ActiveCallState && state.remoteUid == null) {
    // accepted, but the other phone has not shown up in the audio channel yet
    return Text(tr("Connecting audio..."),style: style,);
  }
  if (state is ActiveCallState) {return CallTimer(connectedAt: state.connectedAt);}
  if (state is OutgoingCallState) {return Text(tr("Ringing..."),style: style,);}
  if (state is EndedCallState) {return Padding(padding: const EdgeInsets.symmetric(horizontal: 32),child: Text(tr(state.reason),textAlign: TextAlign.center,style: overStyle,));}
  if (state is ErrorCallState) {return Padding(padding: const EdgeInsets.symmetric(horizontal: 32),child: Text(tr(state.message),textAlign: TextAlign.center,style: overStyle.copyWith(color: const Color(0xFFB45309)),));}
  return Text("",style: style,);
}

Widget _controls(double height,double width,BuildContext context,CallStates state,VoidCallback onAccept,VoidCallback onDecline,VoidCallback onMute,VoidCallback onSpeaker,VoidCallback onEnd){
  if (state is IncomingCallState) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: width*0.08),
      child: Row(
        children: [
          Expanded(child: _bigButton(context, "Decline", Icons.call_end_rounded, const Color(0xFFC73E3E), onDecline)),
          const SizedBox(width: 14,),
          Expanded(child: _bigButton(context, "Answer", Icons.call_rounded, const Color(0xFF15803D), onAccept)),
        ],
      ),
    );
  }
  if (state is InCallState) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: width*0.08),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _toggleButton(context, state.muted ? "Unmute" : "Mute", state.muted ? Icons.mic_off_rounded : Icons.mic_rounded, state.muted, onMute)),
              const SizedBox(width: 14,),
              Expanded(child: _toggleButton(context, "Speaker", Icons.volume_up_rounded, state.speaker, onSpeaker)),
            ],
          ),
          const SizedBox(height: 14,),
          _bigButton(context, state is ActiveCallState ? "End call" : "Cancel", Icons.call_end_rounded, const Color(0xFFC73E3E), onEnd),
        ],
      ),
    );
  }
  return const SizedBox(height: 56,);
}

Widget _bigButton(BuildContext context,String label,IconData icon,Color color,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    child: Container(
      height: 60,
      color: color,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon,color: Colors.white,size: Responsive.icon(context, 22),),
          const SizedBox(width: 8,),
          Text(tr(label),style: TextStyle(fontFamily: Fonts.urbanist,color: Colors.white,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 16)),),
        ],
      ),
    ),
  );
}

Widget _toggleButton(BuildContext context,String label,IconData icon,bool active,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    child: Container(
      height: 56,
      color: active ? const Color(0xFF2E3790) : const Color(0xFFF1F2F8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon,color: active ? Colors.white : const Color(0xFF2E3790),size: Responsive.icon(context, 20),),
          const SizedBox(width: 8,),
          Text(tr(label),style: TextStyle(fontFamily: Fonts.urbanist,color: active ? Colors.white : const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 14)),),
        ],
      ),
    ),
  );
}
