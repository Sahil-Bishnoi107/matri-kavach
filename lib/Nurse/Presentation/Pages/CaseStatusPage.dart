import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:matri_kavach/Common/Widgets/StatusPill.dart';
import 'package:matri_kavach/Common/Widgets/PageFrame.dart';
import 'package:matri_kavach/Common/Widgets/PaintedBackground.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Nurse/Presentation/Widgets/ArrivalOutcomeCard.dart';
import 'package:matri_kavach/Referral/Domain/CaseEvent.dart';
import 'package:matri_kavach/Referral/Domain/ReferralCase.dart';
import 'package:matri_kavach/Referral/Domain/RoutingEngine.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralBloc.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralEvents.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralStates.dart';
import 'package:matri_kavach/Timeline/Presentation/Pages/TimelinePage.dart';

class CaseStatusPage extends StatefulWidget {
  final String caseId;
  const CaseStatusPage({super.key,required this.caseId});

  @override
  State<CaseStatusPage> createState() => _CaseStatusPageState();
}

class _CaseStatusPageState extends State<CaseStatusPage> {
  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    DistrictStates dState = BlocProvider.of<DistrictBloc>(context).state;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: BlocBuilder<ReferralBloc, ReferralStates>(
        builder: (context, state) {
          if (state is LoadedReferralState && state.byId(widget.caseId) != null && dState is LoadedDistrictState) {
            ReferralCase c = state.byId(widget.caseId)!;
            DistrictData d = dState.district;
            bool done = c.status == CaseStatus.closed || c.status == CaseStatus.discharged || c.status == CaseStatus.notArrived || c.status == CaseStatus.transferred;
            return PageFrame(
              title: "${c.id} · ${c.emergency.label}",
              subtitle: "${c.patient.name} · ${c.patient.bloodGroup ?? "blood group unknown"}",
              background: const PaintedBackground(kind: "contours",bandHeight: 130,),
              child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(horizontal: width*0.04),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: height*0.022,),
                          if(c.rerouted && c.isWaiting) _rerouteBanner(context, d.facility(c.primaryId!).name),
                          if(c.rerouted && c.isWaiting) SizedBox(height: height*0.012,),
                          if(c.isWaiting && c.deadline != null) _waitingCard(height, width, context, c, d, state.now),
                          if(c.isWaiting && c.deadline == null) _districtCard(context, c),
                          if(c.status == CaseStatus.confirmed || c.status == CaseStatus.teamReady) _confirmedCard(height, width, context, c, d),
                          if(done) _closedCard(context, c, d),
                          if(c.isWaiting) SizedBox(height: height*0.015,),
                          if(c.isWaiting) _askedTitle(context),
                          if(c.isWaiting) Container(
                            decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
                            child: Column(
                              children: [
                                if(c.primaryId != null) _askedRow(context, d.facility(c.primaryId!).name, c.status == CaseStatus.escalated ? "Fallback" : "First choice", false, c.backupId == null),
                                if(c.backupId != null) _askedRow(context, d.facility(c.backupId!).name, "Backup", c.backupHeld, true),
                              ],
                            ),
                          ),
                          SizedBox(height: height*0.015,),
                          if(c.ambulanceId != null) _ambulanceRow(context, d.ambulances.firstWhere((a) => a.id == c.ambulanceId).name, d.phc.name, c.sentAt),
                          if(c.status == CaseStatus.confirmed || c.status == CaseStatus.teamReady) SizedBox(height: height*0.015,),
                          if(c.status == CaseStatus.confirmed || c.status == CaseStatus.teamReady) ArrivalOutcomeCard(emergency: c.emergency,onSubmit: _onSubmitArrival,),
                          SizedBox(height: height*0.02,),
                          _timelinePreview(context, c, () => _openTimeline(c.id)),
                          SizedBox(height: height*0.03,),
                        ],
                      ),
                    ),
            );
          }
          return const Center(child: CircularProgressIndicator(color: Color(0xFF15803D)));
        },
      ),
    );
  }

  void _openTimeline(String caseId){
    Navigator.push(context, MaterialPageRoute(builder: (_) => TimelinePage(caseId: caseId)));
  }

  void _onSubmitArrival(int arrival,bool? everythingReady,String? missingItem,String? outcome){
    BlocProvider.of<ReferralBloc>(context).add(CloseCaseEvent(caseId: widget.caseId,arrival: arrival,everythingReady: everythingReady,missingItem: missingItem,outcome: outcome));
  }
}


Widget _rerouteBanner(BuildContext context,String hospital){
  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFCDEBD6))),
    child: Row(
      children: [
        SvgPicture.asset("assets/svg/pin.svg",height: 26,),
        const SizedBox(width: 10,),
        Expanded(child: Text("Rerouted: now asking $hospital. Driver and EMT have the new route.",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),)),
      ],
    ),
  );
}

Widget _waitingCard(double height,double width,BuildContext context,ReferralCase c,DistrictData d,DateTime now){
  int total = c.stage == "call" ? 60 : 120;
  int left = c.deadline!.difference(now).inSeconds.clamp(0, total);
  String mmss = "${(left ~/ 60)}:${(left % 60).toString().padLeft(2, "0")}";
  bool calling = c.stage == "call";
  return ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: Container(
      width: width,
      color: calling ? const Color(0xFFD92D20) : const Color(0xFF15803D),
      child: Stack(
        children: [
          const Positioned.fill(child: PaintedBackground(kind: "cardRings",color: Colors.white,)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18,vertical: 20),
            child: Row(
              children: [
                SizedBox(
                  height: 92,width: 92,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(child: CircularProgressIndicator(value: left / total,strokeWidth: 7,color: Colors.white,backgroundColor: Colors.white.withValues(alpha: 0.2),strokeCap: StrokeCap.round,)),
                      Text(mmss,style: TextStyle(fontFamily: Fonts.urbanist,color: Colors.white,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 21)),),
                    ],
                  ),
                ),
                const SizedBox(width: 18,),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(calling ? "Calling the labour room" : "Waiting for the hospital's yes",style: TextStyle(fontFamily: Fonts.urbanist,color: Colors.white,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 18),height: 1.2),),
                      const SizedBox(height: 5,),
                      Text(calling ? "No reply in 2:00. Automatic call and urgent alert to ${d.facility(c.primaryId!).name}." : "The ambulance is already on its way. No reply in 2:00 rings the labour room.",style: TextStyle(fontFamily: Fonts.urbanist,color: calling ? const Color(0xFFFFE4E1) : const Color(0xFFCDEBD6),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13),height: 1.4),),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _districtCard(BuildContext context,ReferralCase c){
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: const Color(0xFFFEF3F2),borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFFECDCA))),
    child: Text("Fallback said no. The district officer and doctors decide now. Case ${c.id} was flagged to the district.",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFB42318),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13),height: 1.4),),
  );
}

Widget _confirmedCard(double height,double width,BuildContext context,ReferralCase c,DistrictData d){
  String name = d.facility(c.confirmedId!).name;
  DateTime expected = (c.sentAt ?? c.confirmedAt!).add(Duration(minutes: RoutingEngine.eta(d.facility(c.confirmedId!).km)));
  bool team = c.status == CaseStatus.teamReady;
  return ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: Container(
      width: width,
      color: const Color(0xFF15803D),
      child: Stack(
        children: [
          const Positioned.fill(child: PaintedBackground(kind: "cardRings",color: Colors.white,)),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SvgPicture.asset("assets/svg/ic_check.svg",height: 32,),
                    const SizedBox(width: 10,),
                    Expanded(child: Text("$name: ${c.readyInMin != null ? "ready in ${c.readyInMin} min" : "all ready"}",style: TextStyle(fontFamily: Fonts.urbanist,color: Colors.white,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 18)),)),
                  ],
                ),
                const SizedBox(height: 10,),
                Text("Expected about ${DateFormat("HH:mm").format(expected)}",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFCDEBD6),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 14)),),
                const SizedBox(height: 10,),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10,vertical: 6),
                  decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(6)),
                  child: Text(team ? "Team at the door" : "Team getting ready",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF15803D),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _closedCard(BuildContext context,ReferralCase c,DistrictData d){
  String where = c.confirmedId != null ? d.facility(c.confirmedId!).name : "";
  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
    child: Row(
      children: [
        SvgPicture.asset("assets/svg/ic_check.svg",height: 32,),
        const SizedBox(width: 12,),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Loop closed",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 16)),),
              Text("$where${c.outcome != null ? " · ${c.outcome}" : ""}${c.readyOnArrival == "no" ? " · mismatch reported" : ""}",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
            ],
          ),
        ),
        StatusPill(status: c.status),
      ],
    ),
  );
}

Widget _askedTitle(BuildContext context){
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text("Hospitals asked",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
  );
}

Widget _askedRow(BuildContext context,String name,String tag,bool held,bool isLast){
  bool backup = tag == "Backup";
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14,vertical: 12),
    decoration: BoxDecoration(border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFF2F4F7)))),
    child: Row(
      children: [
        Container(height: 8,width: 8,decoration: BoxDecoration(color: held ? const Color(0xFF15803D) : const Color(0xFFF79009),shape: BoxShape.circle),),
        const SizedBox(width: 12,),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
              Text(held ? "Said ready · held until the nearer one answers" : "Waiting for reply",style: TextStyle(fontFamily: Fonts.urbanist,color: held ? const Color(0xFF15803D) : const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8,vertical: 4),
          decoration: BoxDecoration(color: backup ? const Color(0xFFF2F4F7) : const Color(0xFFE8F5EC),borderRadius: BorderRadius.circular(6)),
          child: Text(tag,style: TextStyle(fontFamily: Fonts.urbanist,color: backup ? const Color(0xFF475467) : const Color(0xFF15803D),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
        ),
      ],
    ),
  );
}

Widget _ambulanceRow(BuildContext context,String ambulance,String phc,DateTime? sentAt){
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14,vertical: 12),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
    child: Row(
      children: [
        SvgPicture.asset("assets/svg/ambulance_side.svg",height: 40,),
        const SizedBox(width: 12,),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ambulance,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
              Text("Coming to $phc${sentAt != null ? " · sent at ${DateFormat("HH:mm").format(sentAt)}" : ""}",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _timelinePreview(BuildContext context,ReferralCase c,VoidCallback onTap){
  List<CaseEvent> last = c.events.length > 4 ? c.events.sublist(c.events.length - 4) : c.events;
  List<CaseEvent> shown = last.reversed.toList();
  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text("Timeline",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),)),
            InkWell(onTap: onTap,child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text("See all ${c.events.length}",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF15803D),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
            )),
          ],
        ),
        const SizedBox(height: 12,),
        for(int i = 0; i < shown.length; i++) _timelineRow(context, shown[i], i == 0, i == shown.length - 1),
      ],
    ),
  );
}

Widget _timelineRow(BuildContext context,CaseEvent e,bool isFirst,bool isLast){
  return IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          children: [
            const SizedBox(height: 4,),
            Container(height: 10,width: 10,decoration: BoxDecoration(color: isLast && !isFirst ? const Color(0xFF98A2B3) : const Color(0xFF15803D),shape: BoxShape.circle),),
            if(!isLast) Expanded(child: Container(width: 2,color: const Color(0xFFE4E7EC),)),
          ],
        ),
        const SizedBox(width: 12,),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(DateFormat("HH:mm").format(e.time),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF15803D),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
                Text(e.text,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13),height: 1.35),),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
