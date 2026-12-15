import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:matri_kavach/Common/Widgets/PaintedBackground.dart';
import 'package:matri_kavach/Common/Widgets/RouteProgress.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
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
      backgroundColor: const Color(0xFFFBF7F6),
      body: BlocBuilder<ReferralBloc, ReferralStates>(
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
                const Positioned.fill(child: PaintedBackground(kind: "rings",)),
                SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.symmetric(horizontal: width*0.04),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(height: height*0.015,),
                              _topRow(context, d.facility(widget.facilityId).name, () => Navigator.pop(context)),
                              SizedBox(height: height*0.02,),
                              _alertCard(context, c, isBackup, start.add(Duration(minutes: eta))),
                              SizedBox(height: height*0.014,),
                              Container(
                                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                                decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
                                child: RouteProgress(progress: progress.clamp(0.04, 0.96),from: d.phc.name,to: "You · $eta min",color: const Color(0xFFD92D20),pinEnd: true,),
                              ),
                              SizedBox(height: height*0.02,),
                              Text("Keep ready",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
                              SizedBox(height: height*0.01,),
                              _keepGrid(width, context, c.emergency.requires),
                              if(c.emergency.safetyNote != null) SizedBox(height: height*0.014,),
                              if(c.emergency.safetyNote != null) _safetyNote(context, c.emergency.safetyNote!),
                              SizedBox(height: height*0.02,),
                            ],
                          ),
                        ),
                      ),
                      _bottomBar(width, context, asked, pickingMinutes),
                    ],
                  ),
                ),
              ],
            );
          }
          return const Center(child: CircularProgressIndicator(color: Color(0xFF15803D)));
        },
      ),
    );
  }

  Widget _bottomBar(double width,BuildContext context,bool asked,bool picking){
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(width*0.04, 14, width*0.04, 14 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(color: Colors.white,border: Border(top: BorderSide(color: Color(0xFFE4E7EC)))),
      child: !asked ? _answered(context) : (picking ? _minutesPicker(context, _onReadyIn, _onCancelMinutes) : _replyButtons(context, _onAllReady, _onPickMinutes, _onNotAvailable)),
    );
  }

  void _onAllReady(){
    BlocProvider.of<ReferralBloc>(context).add(HospitalReplyEvent(caseId: widget.caseId,facilityId: widget.facilityId,reply: 1));
    Navigator.pop(context);
  }

  void _onPickMinutes(){
    setState(() { pickingMinutes = true; });
  }

  void _onCancelMinutes(){
    setState(() { pickingMinutes = false; });
  }

  void _onReadyIn(int minutes){
    BlocProvider.of<ReferralBloc>(context).add(HospitalReplyEvent(caseId: widget.caseId,facilityId: widget.facilityId,reply: 2,minutes: minutes));
    Navigator.pop(context);
  }

  void _onNotAvailable(){
    BlocProvider.of<ReferralBloc>(context).add(HospitalReplyEvent(caseId: widget.caseId,facilityId: widget.facilityId,reply: 3));
    Navigator.pop(context);
  }
}

Widget _topRow(BuildContext context,String facility,VoidCallback onClose){
  return Row(
    children: [
      Expanded(child: Text("$facility labour room",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF475467),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 14)),)),
      InkWell(
        onTap: onClose,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 40,width: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(8),border: Border.all(color: const Color(0xFFE4E7EC))),
          child: SvgPicture.asset("assets/svg/ic_close.svg",height: 18,),
        ),
      ),
    ],
  );
}

Widget _alertCard(BuildContext context,ReferralCase c,bool isBackup,DateTime arrives){
  String tag = c.status == CaseStatus.escalated ? "FALLBACK" : (isBackup ? "BACKUP" : "FIRST CHOICE");
  return ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: Container(
      width: double.infinity,
      color: const Color(0xFFD92D20),
      child: Stack(
        children: [
          const Positioned.fill(child: PaintedBackground(kind: "cardRings",color: Colors.white,)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(height: 8,width: 8,decoration: const BoxDecoration(color: Colors.white,shape: BoxShape.circle),),
                    const SizedBox(width: 8,),
                    Text("INCOMING · $tag",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFFFE4E1),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12),letterSpacing: 1.2),),
                  ],
                ),
                const SizedBox(height: 12,),
                Padding(
                  padding: const EdgeInsets.only(right: 70),
                  child: Text(c.emergency.label,style: TextStyle(fontFamily: Fonts.urbanist,color: Colors.white,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 28),height: 1.1),),
                ),
                const SizedBox(height: 14,),
                Row(
                  children: [
                    _fact(context, c.patient.bloodGroup ?? "?", "blood", const Color(0xFFB42318)),
                    const SizedBox(width: 8,),
                    _fact(context, "${c.patient.age ?? "?"}", "age", const Color(0xFF1D2939)),
                    const SizedBox(width: 8,),
                    _fact(context, DateFormat("HH:mm").format(arrives), "arrives", const Color(0xFF1D2939)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _fact(BuildContext context,String value,String label,Color color){
  return Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          Text(value,style: TextStyle(fontFamily: Fonts.urbanist,color: color,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 20)),),
          Text(label,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 12)),),
        ],
      ),
    ),
  );
}

Widget _keepGrid(double width,BuildContext context,List<String> ids){
  double itemWidth = (width*0.92 - 8) / 2;
  return Wrap(
    spacing: 8,runSpacing: 8,
    children: [
      for(String id in ids) SizedBox(width: itemWidth,child: _keepItem(context, Checklists.item(id).short)),
    ],
  );
}

Widget _keepItem(BuildContext context,String text){
  return Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(8),border: Border.all(color: const Color(0xFFE4E7EC))),
    child: Row(
      children: [
        SvgPicture.asset("assets/svg/ic_check.svg",height: 16,),
        const SizedBox(width: 8,),
        Expanded(child: Text(text[0].toUpperCase() + text.substring(1),maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),)),
      ],
    ),
  );
}

Widget _safetyNote(BuildContext context,String note){
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFFFEF3F2),borderRadius: BorderRadius.circular(8),border: Border.all(color: const Color(0xFFFECDCA))),
    child: Text(note,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFB42318),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13),height: 1.4),),
  );
}

Widget _replyButtons(BuildContext context,VoidCallback onAll,VoidCallback onMinutes,VoidCallback onNo){
  return Column(
    children: [
      _replyButton(context, "All ready, send her", const Color(0xFF15803D), Colors.white, null, 54, onAll),
      const SizedBox(height: 8,),
      Row(
        children: [
          Expanded(child: _replyButton(context, "Ready in __ min", Colors.white, const Color(0xFF1D2939), const Color(0xFFD0D5DD), 50, onMinutes)),
          const SizedBox(width: 8,),
          Expanded(child: _replyButton(context, "Not available", const Color(0xFFFEF3F2), const Color(0xFFB42318), const Color(0xFFFECDCA), 50, onNo)),
        ],
      ),
    ],
  );
}

Widget _replyButton(BuildContext context,String label,Color bg,Color fg,Color? border,double h,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Container(
      height: h,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg,borderRadius: BorderRadius.circular(10),border: border != null ? Border.all(color: border) : null),
      child: Text(label,style: TextStyle(fontFamily: Fonts.urbanist,color: fg,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, h > 52 ? 17 : 15)),),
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
          Expanded(child: Text("Ready in how many minutes?",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),)),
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
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: const Color(0xFFE8F5EC),borderRadius: BorderRadius.circular(8)),
                  child: Text("$m",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF15803D),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 18)),),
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
      Expanded(child: Text("No reply needed from this hospital any more.",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 14)),)),
    ],
  );
}
