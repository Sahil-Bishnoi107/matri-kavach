import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Common/Widgets/StatusPill.dart';
import 'package:matri_kavach/Common/Widgets/PageFrame.dart';
import 'package:matri_kavach/Common/Widgets/PaintedBackground.dart';
import 'package:matri_kavach/District/Domain/Checkin.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/District/Domain/Facility.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictEvents.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/LabourRoom/Presentation/Pages/CheckinPage.dart';
import 'package:matri_kavach/LabourRoom/Presentation/Pages/IncomingPage.dart';
import 'package:matri_kavach/Referral/Domain/Checklists.dart';
import 'package:matri_kavach/Referral/Domain/ReferralCase.dart';
import 'package:matri_kavach/Referral/Domain/RoutingEngine.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralBloc.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralEvents.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralStates.dart';

class LabourHomePage extends StatefulWidget {
  final String facilityId;
  const LabourHomePage({super.key,required this.facilityId});

  @override
  State<LabourHomePage> createState() => _LabourHomePageState();
}

class _LabourHomePageState extends State<LabourHomePage> {
  Set<String> rung = {};

  @override
  void initState() {
    super.initState();
    ReferralStates rs = BlocProvider.of<ReferralBloc>(context).state;
    if(rs is LoadedReferralState){
      for(ReferralCase c in rs.cases){
        if(c.asks(widget.facilityId)){rung.add(c.id);}
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: BlocListener<ReferralBloc, ReferralStates>(
        listener: _onReferralState,
        child: BlocBuilder<DistrictBloc, DistrictStates>(
          builder: (context, dState) {
            if (dState is LoadedDistrictState) {
              DistrictData d = dState.district;
              Facility f = d.facility(widget.facilityId);
              Checkin? ci = d.checkins[f.id];
              bool isFull = d.fullAt[f.id] != null && DateTime.now().difference(d.fullAt[f.id]!) < RoutingEngine.fullLength;
              return PageFrame(
                title: "${f.name} labour room",
                subtitle: "In-charge: ${f.inCharge}",
                background: const PaintedBackground(kind: "contours",bandHeight: 250,),
                child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(horizontal: width*0.04),
                        child: BlocBuilder<ReferralBloc, ReferralStates>(
                          builder: (context, rState) {
                            List<ReferralCase> cases = rState is LoadedReferralState ? rState.cases : [];
                            List<ReferralCase> incoming = cases.where((c) => c.asks(f.id)).toList();
                            List<ReferralCase> mine = cases.where((c) => c.confirmedId == f.id).toList();
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(height: height*0.022,),
                                for(ReferralCase c in incoming) _incomingTile(context, c, c.backupId == f.id, () => _openIncoming(c.id)),
                                if(incoming.isNotEmpty) SizedBox(height: height*0.01,),
                                _readinessCard(height, width, context, ci, isFull),
                                SizedBox(height: height*0.015,),
                                _checkinCard(context, _openCheckin),
                                SizedBox(height: height*0.014,),
                                _fullRow(context, isFull, _onFull, _onOpen),
                                SizedBox(height: height*0.026,),
                                Text("Mothers coming here",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 17)),),
                                SizedBox(height: height*0.012,),
                                if(mine.isEmpty) Text("No mothers confirmed for this room yet.",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
                                for(ReferralCase c in mine) _confirmedTile(context, c, d, () => _onTeam(c.id), () => _onDischarge(c.id), _onFeedback),
                                SizedBox(height: height*0.03,),
                              ],
                            );
                          },
                        ),
                      ),
              );
            }
            return const Center(child: Text("Failed to load district"));
          },
        ),
      ),
    );
  }

  void _onReferralState(BuildContext context,ReferralStates state){
    if(state is! LoadedReferralState){return;}
    for(ReferralCase c in state.cases){
      if(c.asks(widget.facilityId) && !rung.contains(c.id)){
        rung.add(c.id);
        _openIncoming(c.id);
        return;
      }
    }
  }

  void _openIncoming(String caseId){
    Navigator.push(context, MaterialPageRoute(builder: (_) => IncomingPage(caseId: caseId,facilityId: widget.facilityId)));
  }

  void _openCheckin(){
    Navigator.push(context, MaterialPageRoute(builder: (_) => CheckinPage(facilityId: widget.facilityId)));
  }

  void _onFull(){
    BlocProvider.of<DistrictBloc>(context).add(SetFullEvent(facilityId: widget.facilityId,isFull: true));
  }

  void _onOpen(){
    BlocProvider.of<DistrictBloc>(context).add(SetFullEvent(facilityId: widget.facilityId,isFull: false));
  }

  void _onTeam(String caseId){
    BlocProvider.of<ReferralBloc>(context).add(TeamReadyEvent(caseId: caseId));
  }

  void _onDischarge(String caseId){
    BlocProvider.of<ReferralBloc>(context).add(DischargeEvent(caseId: caseId));
  }

  void _onFeedback(String caseId,String answer){
    BlocProvider.of<ReferralBloc>(context).add(FeedbackEvent(caseId: caseId,answer: answer));
  }
}

Widget _incomingTile(BuildContext context,ReferralCase c,bool isBackup,VoidCallback onTap){
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          color: const Color(0xFFD92D20),
          child: Stack(
            children: [
              const Positioned.fill(child: PaintedBackground(kind: "cardRings",color: Colors.white,)),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    SvgPicture.asset("assets/svg/ic_bell.svg",height: 40,),
                    const SizedBox(width: 12,),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("INCOMING${isBackup ? " · BACKUP" : ""}",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFFFE4E1),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 11),letterSpacing: 1),),
                          Text("${c.emergency.label} · ${c.patient.bloodGroup ?? "?"}",style: TextStyle(fontFamily: Fonts.urbanist,color: Colors.white,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10,vertical: 6),
                      decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(6)),
                      child: Text("Reply",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFB42318),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _checkinCard(BuildContext context,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: double.infinity,
        color: const Color(0xFF15803D),
        child: Stack(
          children: [
            const Positioned.fill(child: PaintedBackground(kind: "cardRings",color: Colors.white,)),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  SvgPicture.asset("assets/svg/mic_card.svg",height: 52,),
                  const SizedBox(width: 14,),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Shift check-in",style: TextStyle(fontFamily: Fonts.urbanist,color: Colors.white,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 17)),),
                        const SizedBox(height: 2,),
                        Text("Speak in Hindi or English · 20 seconds",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFCDEBD6),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
                      ],
                    ),
                  ),
                  SvgPicture.asset("assets/svg/ic_chevron.svg",height: 20,colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _readinessCard(double height,double width,BuildContext context,Checkin? ci,bool isFull){
  int yes = 0;
  int no = 0;
  int blank = 0;
  List<String> missing = [];
  if(ci != null){
    for(MapEntry<String, bool?> e in ci.items.entries){
      if(e.value == true){yes++;}
      else if(e.value == false){no++;missing.add(Checklists.item(e.key).short);}
      else{blank++;}
    }
  }
  int total = yes + no + blank;
  bool old = ci != null && DateTime.now().difference(ci.time) >= RoutingEngine.shiftLength;
  List<MapEntry<String, int>> blood = ci == null ? [] : ci.bloodUnits.entries.toList();
  blood.sort((a, b) => b.value.compareTo(a.value));
  String gap = [if(missing.isNotEmpty) "No ${missing.first}", if(no > 1) "${no - 1} more missing", if(blank > 0) "$blank not said"].join(" · ");
  return Container(
    width: width,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              height: 64,width: 64,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(child: CircularProgressIndicator(value: total == 0 ? 0 : yes / total,strokeWidth: 7,color: const Color(0xFF15803D),backgroundColor: const Color(0xFFE8F5EC),strokeCap: StrokeCap.round,)),
                  Text(total == 0 ? "--" : "$yes/$total",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
                ],
              ),
            ),
            const SizedBox(width: 14,),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text("Ready tonight",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 17)),)),
                      const SizedBox(width: 8,),
                      StatusPill(status: isFull ? "FULL" : (ci == null || old ? "UNCERTAIN" : "READY")),
                    ],
                  ),
                  const SizedBox(height: 3,),
                  Text(ci == null ? "No check-in this shift: you get no referrals" : "Checked in ${DateFormat("HH:mm").format(ci.time)} by ${ci.by}${ci.source == "voice" ? " · voice" : ""}${old ? " · old" : ""}",style: TextStyle(fontFamily: Fonts.urbanist,color: ci == null || old ? const Color(0xFFB42318) : const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
                  if(gap.isNotEmpty) Text(gap,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFB42318),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
                ],
              ),
            ),
          ],
        ),
        if(ci != null) const SizedBox(height: 14,),
        if(ci != null) Row(
          children: [
            _count(context, "${ci.nursesOnDuty}", "nurses"),
            for(MapEntry<String, int> b in blood.take(3)) ...[
              SizedBox(width: width*0.02,),
              _count(context, "${b.value}", b.key),
            ],
          ],
        ),
      ],
    ),
  );
}

Widget _count(BuildContext context,String value,String label){
  return Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: const Color(0xFFF5F7FA),borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          Text(value,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 16)),),
          Text(label,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 12)),),
        ],
      ),
    ),
  );
}

Widget _fullRow(BuildContext context,bool isFull,VoidCallback onFull,VoidCallback onOpen){
  return Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
    child: Row(
      children: [
        _segment(context, "Taking mothers", !isFull, const Color(0xFF15803D), const Color(0xFFE8F5EC), isFull ? onOpen : null),
        _segment(context, "Full for 2 hours", isFull, const Color(0xFFB42318), const Color(0xFFFEECEB), isFull ? null : onFull),
      ],
    ),
  );
}

Widget _segment(BuildContext context,String label,bool selected,Color fg,Color bg,VoidCallback? onTap){
  return Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: selected ? bg : Colors.transparent,borderRadius: BorderRadius.circular(8)),
        child: Text(label,style: TextStyle(fontFamily: Fonts.urbanist,color: selected ? fg : const Color(0xFF667085),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
      ),
    ),
  );
}

Widget _confirmedTile(BuildContext context,ReferralCase c,DistrictData d,VoidCallback onTeam,VoidCallback onDischarge,void Function(String,String) onFeedback){
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SvgPicture.asset(c.emergency.svg,height: 44,),
            const SizedBox(width: 12,),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("${c.id} · ${c.emergency.label}",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
                  Text("${c.patient.bloodGroup ?? "?"} · age ${c.patient.age ?? "?"}",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
                ],
              ),
            ),
            StatusPill(status: c.status),
          ],
        ),
        if(c.emergency.needsBlood) const SizedBox(height: 12,),
        if(c.emergency.needsBlood) Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 10),
          decoration: BoxDecoration(color: const Color(0xFFF5F7FA),borderRadius: BorderRadius.circular(8)),
          child: Text("Blood bank holding 1 unit of ${c.patient.bloodGroup ?? "her group"}",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF475467),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
        ),
        if(c.status == CaseStatus.confirmed) const SizedBox(height: 12,),
        if(c.status == CaseStatus.confirmed) BigButton(label: "Team at the door",color: const Color(0xFF15803D),onTap: onTeam,),
        if(c.status == CaseStatus.closed) const SizedBox(height: 12,),
        if(c.status == CaseStatus.closed) BigButton(label: "Discharged",color: const Color(0xFF15803D),onTap: onDischarge,),
        if(c.status == CaseStatus.discharged && c.feedback == null) const SizedBox(height: 10,),
        if(c.status == CaseStatus.discharged && c.feedback == null) Text("Was the referral on time?",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
        if(c.status == CaseStatus.discharged && c.feedback == null) const SizedBox(height: 6,),
        if(c.status == CaseStatus.discharged && c.feedback == null) Wrap(spacing: 6,runSpacing: 6,children: [
          for(String a in ["1 On time", "2 Should have come earlier", "3 Could have been managed at the PHC"]) _feedbackChip(context, a, () => onFeedback(c.id, a)),
        ],),
        if(c.feedback != null) const SizedBox(height: 8,),
        if(c.feedback != null) Text("Feedback sent: ${c.feedback}",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF15803D),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
      ],
    ),
  );
}

Widget _feedbackChip(BuildContext context,String label,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 9),
      decoration: BoxDecoration(color: const Color(0xFFF5F7FA),borderRadius: BorderRadius.circular(8),border: Border.all(color: const Color(0xFFE4E7EC))),
      child: Text(label,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
    ),
  );
}
