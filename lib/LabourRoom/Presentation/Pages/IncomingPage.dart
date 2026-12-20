import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:matri_kavach/Common/Widgets/RouteProgress.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Language/Presentation/Widgets/LangSwitch.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Referral/Domain/Checklists.dart';
import 'package:matri_kavach/Referral/Domain/ReferralCase.dart';
import 'package:matri_kavach/Referral/Domain/RoutingEngine.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralBloc.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralEvents.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralStates.dart';

class IncomingPage extends StatefulWidget {
  final String caseId;
  final String facilityId;
  const IncomingPage({super.key,required this.caseId,required this.facilityId});

  @override
  State<IncomingPage> createState() => _IncomingPageState();
}

class _IncomingPageState extends State<IncomingPage> {
  bool pickingMinutes = false;
  bool sending = false;
  Set<String> done = {};

  @override
  void initState() {
    super.initState();
    HapticFeedback.vibrate();
  }

  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    DistrictStates dState = BlocProvider.of<DistrictBloc>(context).state;
    return Scaffold(
      backgroundColor: Colors.white,
      body: BlocConsumer<ReferralBloc, ReferralStates>(
        listener: _onReferralState,
        builder: (context, state) {
          if (state is LoadedReferralState && state.byId(widget.caseId) != null && dState is LoadedDistrictState) {
            ReferralCase c = state.byId(widget.caseId)!;
            DistrictData d = dState.district;
            bool asked = c.asks(widget.facilityId);
            bool isBackup = c.backupId == widget.facilityId;
            int eta = RoutingEngine.eta(d.facility(widget.facilityId).km);
            DateTime start = c.sentAt ?? state.now;
            double progress = state.now.difference(start).inSeconds / (eta * 60);
            return Stack(
              children: [
                SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.symmetric(horizontal: width*0.06),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(height: height*0.015,),
                              _topRow(context, d.facility(widget.facilityId).name, () => Navigator.pop(context)),
                              SizedBox(height: height*0.02,),
                              _alertCard(context, c, isBackup, d.phc.name, (eta - state.now.difference(start).inMinutes).clamp(0, eta)),
                              SizedBox(height: height*0.024,),
                              RouteProgress(progress: progress.clamp(0.04, 0.96),from: d.phc.name,to: trf("You · arrives about {0}", [DateFormat("HH:mm").format(start.add(Duration(minutes: eta)))]),pinEnd: true,),
                              SizedBox(height: height*0.03,),
                              _keepLabel(context, done.length, c.emergency.requires.length),
                              _keepList(context, c.emergency.requires, done, _onTick),
                              if(c.emergency.safetyNote != null) SizedBox(height: height*0.014,),
                              if(c.emergency.safetyNote != null) _safetyNote(context, c.emergency.safetyNote!),
                              SizedBox(height: height*0.02,),
                            ],
                          ),
                        ),
                      ),
                      _bottomBar(width, context, asked, pickingMinutes, sending),
                    ],
                  ),
                ),
              ],
            );
          }
          return const Center(child: CircularProgressIndicator(color: Color(0xFF2E3790)));
        },
      ),
    );
  }

  Widget _bottomBar(double width,BuildContext context,bool asked,bool picking,bool sending){
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(width*0.06, 14, width*0.06, 14 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(color: Colors.white,border: Border(top: BorderSide(color: Color(0xFFE3E6F0)))),
      child: sending ? _sending(context) : !asked ? _answered(context) : (picking ? _minutesPicker(context, _onReadyIn, _onCancelMinutes) : _replyButtons(context, _onAllReady, _onPickMinutes, _onNotAvailable)),
    );
  }

  void _onTick(String id){
    setState(() {if(!done.add(id)){done.remove(id);}});
  }

  // the page closes only once the server has the reply
  void _onReferralState(BuildContext context,ReferralStates state){
    if(!sending){return;}
    if(state is ActionDoneReferralState && state.caseId == widget.caseId && state.action == "reply"){
      Navigator.pop(context);
    }
    else if(state is ActionFailedReferralState && state.caseId == widget.caseId && state.action == "reply"){
      setState(() { sending = false; });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr("Reply not sent. Check the internet and try again, or call the PHC."))));
    }
  }

  void _onAllReady(){
    setState(() { sending = true; });
    BlocProvider.of<ReferralBloc>(context).add(HospitalReplyEvent(caseId: widget.caseId,facilityId: widget.facilityId,reply: 1));
  }

  void _onPickMinutes(){
    setState(() { pickingMinutes = true; });
  }

  void _onCancelMinutes(){
    setState(() { pickingMinutes = false; });
  }

  void _onReadyIn(int minutes){
    setState(() { sending = true; pickingMinutes = false; });
    BlocProvider.of<ReferralBloc>(context).add(HospitalReplyEvent(caseId: widget.caseId,facilityId: widget.facilityId,reply: 2,minutes: minutes));
  }

  void _onNotAvailable(){
    setState(() { sending = true; });
    BlocProvider.of<ReferralBloc>(context).add(HospitalReplyEvent(caseId: widget.caseId,facilityId: widget.facilityId,reply: 3));
  }
}

Widget _sending(BuildContext context){
  return Container(
    height: 56,
    alignment: Alignment.center,
    color: const Color(0xFFECEFFD),
    child: Text(tr("Sending reply..."),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 16)),),
  );
}

Widget _topRow(BuildContext context,String facility,VoidCallback onClose){
  return Row(
    children: [
      InkWell(
        onTap: onClose,
        borderRadius: BorderRadius.zero,
        child: Container(
          height: 34,width: 34,
          alignment: Alignment.centerLeft,
          child: SvgPicture.asset("assets/svg/ic_close.svg",height: 18,),
        ),
      ),
      const SizedBox(width: 8,),
      Expanded(child: Text(trf("{0} labour room", [facility]),textAlign: TextAlign.right,maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),)),
      const SizedBox(width: 10,),
      const LangSwitch(),
    ],
  );
}

Widget _alertCard(BuildContext context,ReferralCase c,bool isBackup,String phc,int minutesLeft){
  String tag = c.status == CaseStatus.escalated ? "FALLBACK" : (isBackup ? "BACKUP" : "FIRST CHOICE");
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
    decoration: const BoxDecoration(color: Colors.white,boxShadow: [BoxShadow(color: Color(0x222E3790),blurRadius: 28,offset: Offset(0, 8))]),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(height: 10,width: 10,color: const Color(0xFFC73E3E),),
            const SizedBox(width: 8,),
            Text("${tr("INCOMING")} · ${tr(tag)}",style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFFC73E3E),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12),letterSpacing: 1.2),),
          ],
        ),
        const SizedBox(height: 10,),
        Text(tr(c.emergency.label),style: TextStyle(fontFamily: Fonts.outfit,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 28),height: 1.1,letterSpacing: -0.5),),
        const SizedBox(height: 4,),
        Text("${c.patient.name} · ${c.id} · ${trf("from {0}", [phc])}",style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
        const SizedBox(height: 16,),
        Container(
          padding: const EdgeInsets.only(top: 14),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFE3E6F0)))),
          child: Row(
            children: [
              _fact(context, c.patient.bloodGroup ?? "?", "blood group", const Color(0xFFC73E3E), false),
              _fact(context, "${c.patient.age ?? "?"}", "years old", const Color(0xFF1B1F4B), true),
              _fact(context, trf("{0} min", [minutesLeft]), "until she arrives", const Color(0xFF2E3790), true),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _fact(BuildContext context,String value,String label,Color color,bool divider){
  return Expanded(
    child: Container(
      padding: EdgeInsets.only(left: divider ? 14 : 0),
      decoration: BoxDecoration(border: divider ? const Border(left: BorderSide(color: Color(0xFFE3E6F0))) : null),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr(value),style: TextStyle(fontFamily: Fonts.outfit,color: color,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 24),height: 1),),
          const SizedBox(height: 4,),
          Text(tr(label),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),),
        ],
      ),
    ),
  );
}

Widget _keepLabel(BuildContext context,int ready,int total){
  return Container(
    padding: const EdgeInsets.only(bottom: 12),
    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFE3E6F0)))),
    child: Row(
      children: [
        Expanded(child: Text(tr("KEEP READY"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12),letterSpacing: 1.2),)),
        Text(trf("{0} of {1} ready", [ready, total]),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
      ],
    ),
  );
}

Widget _keepList(BuildContext context,List<String> ids,Set<String> done,void Function(String) onTick){
  return Column(
    children: [
      for(String id in ids) _keepRow(context, Checklists.item(id).short, done.contains(id), () => onTick(id)),
    ],
  );
}

Widget _keepRow(BuildContext context,String text,bool on,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    child: Container(
      height: 50,
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFEDEFF5)))),
      child: Row(
        children: [
          Container(
            height: 22,width: 22,
            decoration: BoxDecoration(color: on ? const Color(0xFF2E3790) : Colors.white,border: Border.all(color: on ? const Color(0xFF2E3790) : const Color(0xFFC9CDE0),width: 1.5)),
            child: on ? const Icon(Icons.check,color: Colors.white,size: 15) : null,
          ),
          const SizedBox(width: 14,),
          Expanded(child: Text(trCap(text),style: TextStyle(fontFamily: Fonts.nunito,color: on ? const Color(0xFF6B7080) : const Color(0xFF1B1F4B),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 16)),)),
        ],
      ),
    ),
  );
}
Widget _safetyNote(BuildContext context,String note){
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFFFFE9E9),borderRadius: BorderRadius.zero,border: Border.all(color: const Color(0xFFF5C2C2))),
    child: Text(tr(note),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFFC73E3E),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13),height: 1.4),),
  );
}

Widget _replyButtons(BuildContext context,VoidCallback onAll,VoidCallback onMinutes,VoidCallback onNo){
  return Column(
    children: [
      _replyButton(context, "All ready, send her", const Color(0xFFC73E3E), Colors.white, null, 56, onAll),
      const SizedBox(height: 10,),
      Row(
        children: [
          Expanded(child: _replyButton(context, "Ready in __ min", Colors.white, const Color(0xFF2E3790), const Color(0xFFD0D4E4), 48, onMinutes)),
          const SizedBox(width: 10,),
          Expanded(child: _replyButton(context, "Not available", Colors.white, const Color(0xFF6B7080), const Color(0xFFD0D4E4), 48, onNo)),
        ],
      ),
    ],
  );
}

Widget _replyButton(BuildContext context,String label,Color bg,Color fg,Color? border,double h,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.zero,
    child: Container(
      height: h,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg,borderRadius: BorderRadius.zero,border: border != null ? Border.all(color: border) : null),
      child: Text(tr(label),style: TextStyle(fontFamily: Fonts.nunito,color: fg,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, h > 52 ? 17 : 15)),),
    ),
  );
}

Widget _minutesPicker(BuildContext context,void Function(int) onPick,VoidCallback onCancel){
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        children: [
          Expanded(child: Text(tr("Ready in how many minutes?"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),)),
          InkWell(onTap: onCancel,child: Padding(padding: const EdgeInsets.all(4),child: SvgPicture.asset("assets/svg/ic_close.svg",height: 18,))),
        ],
      ),
      const SizedBox(height: 12,),
      Row(
        children: [
          for(int m in [10, 20, 30, 45]) Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: InkWell(
                onTap: () => onPick(m),
                borderRadius: BorderRadius.zero,
                child: Container(
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: const Color(0xFFECEFFD),borderRadius: BorderRadius.zero),
                  child: Text("$m",style: TextStyle(fontFamily: Fonts.outfit,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 18)),),
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

Widget _answered(BuildContext context){
  return Row(
    children: [
      SvgPicture.asset("assets/svg/ic_check.svg",height: 28,),
      const SizedBox(width: 12,),
      Expanded(child: Text(tr("No reply needed from this hospital any more."),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 14)),)),
    ],
  );
}
