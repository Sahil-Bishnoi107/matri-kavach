import 'package:flutter/material.dart';
import 'package:matri_kavach/Helpers/ServerClock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/Auth/Presentation/Widgets/SignOutButton.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:matri_kavach/Call/Presentation/Widgets/CallButton.dart';
import 'package:matri_kavach/Call/Presentation/Widgets/CallScope.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Common/Widgets/StatusPill.dart';
import 'package:matri_kavach/Common/Widgets/PageBand.dart';
import 'package:matri_kavach/Common/Widgets/PageFrame.dart';
import 'package:matri_kavach/District/Domain/Checkin.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/District/Domain/Facility.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictEvents.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Helpers/AppText.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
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
  // the switch slides as soon as it is tapped; it holds there until the server agrees, and slides back if the save fails
  bool? pendingFull;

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
    return CallScope(
      party: "labour:${widget.facilityId}",
      child: Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: BlocListener<ReferralBloc, ReferralStates>(
        listener: _onReferralState,
        child: BlocConsumer<DistrictBloc, DistrictStates>(
          listener: _onDistrictState,
          builder: (context, dState) {
            if (dState is LoadedDistrictState) {
              DistrictData d = dState.district;
              Facility f = d.facility(widget.facilityId);
              Checkin? ci = d.checkins[f.id];
              bool isFull = d.fullAt[f.id] != null && ServerClock.now().difference(d.fullAt[f.id]!) < RoutingEngine.fullLength;
              return PageFrame(
                onLogout: _onLogout,
                title: f.name,
                subtitle: "${tr("Labour room")} · ${f.inCharge}",
                color: const Color(0xFFF6F7FB),
                background: PageBand(bandHeight: height*0.178,shapesHeight: height*0.154,),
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
                                SizedBox(height: height*0.03,),
                                for(ReferralCase c in incoming) _incomingTile(context, c, c.backupId == f.id, () => _openIncoming(c.id)),
                                if(incoming.isNotEmpty) SizedBox(height: height*0.01,),
                                _readinessCard(height, width, context, ci, isFull),
                                SizedBox(height: height*0.014,),
                                _checkinCard(context, _openCheckin),
                                SizedBox(height: height*0.014,),
                                _fullSwitch(context, pendingFull ?? isFull, _onFull, _onOpen),
                                SizedBox(height: height*0.014,),
                                CallButton(party: "labour:${widget.facilityId}",),
                                SizedBox(height: height*0.026,),
                                Text(tr("Mothers coming here"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 17)),),
                                SizedBox(height: height*0.01,),
                                if(mine.isEmpty) Text(tr("No mothers confirmed for this room yet."),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
                                for(ReferralCase c in mine) _confirmedTile(context, c, d, () => _onTeam(c.id), () => _onDischarge(c.id), _onFeedback),
                                SizedBox(height: height*0.03,),
                              ],
                            );
                          },
                        ),
                      ),
              );
            }
            return Center(child: Text(tr("Failed to load district")));
          },
        ),
      ),
    ),
    );
  }

  void _onReferralState(BuildContext context,ReferralStates state){
    if(state is ActionFailedReferralState && state.action != "reply"){
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr("Not saved. Check the internet and try again."))));
      return;
    }
    if(state is! LoadedReferralState){return;}
    for(ReferralCase c in state.cases){
      if(c.asks(widget.facilityId) && !rung.contains(c.id)){
        rung.add(c.id);
        _openIncoming(c.id);
        return;
      }
    }
  }

  void _onDistrictState(BuildContext context,DistrictStates state){
    if(pendingFull == null){return;}
    if(state is SetFullFailedDistrictState){
      setState(() {pendingFull = null;});
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr("Not saved. Check the internet and try again."))));
      return;
    }
    if(state is LoadedDistrictState){
      DateTime? at = state.district.fullAt[widget.facilityId];
      bool full = at != null && ServerClock.now().difference(at) < RoutingEngine.fullLength;
      if(full == pendingFull){setState(() {pendingFull = null;});}
    }
  }

  void _onLogout(){
    confirmSignOut(context);
  }

  void _openIncoming(String caseId){
    Navigator.push(context, MaterialPageRoute(builder: (_) => IncomingPage(caseId: caseId,facilityId: widget.facilityId)));
  }

  void _openCheckin(){
    Navigator.push(context, MaterialPageRoute(builder: (_) => CheckinPage(facilityId: widget.facilityId)));
  }

  void _onFull(){
    if(pendingFull != null){return;}
    setState(() {pendingFull = true;});
    BlocProvider.of<DistrictBloc>(context).add(SetFullEvent(facilityId: widget.facilityId,isFull: true));
  }

  void _onOpen(){
    if(pendingFull != null){return;}
    setState(() {pendingFull = false;});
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
      borderRadius: BorderRadius.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.zero,
        child: Container(
          color: const Color(0xFFC73E3E),
          child: Stack(
            children: [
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
                          Text(tr(isBackup ? "INCOMING · BACKUP" : "INCOMING"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFFFFE9E9),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 11),letterSpacing: 1),),
                          Text("${tr(c.emergency.label)} · ${c.patient.bloodGroup ?? "?"}",style: TextStyle(fontFamily: Fonts.nunito,color: Colors.white,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10,vertical: 6),
                      decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero),
                      child: Text(tr("Reply"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFFC73E3E),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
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
    borderRadius: BorderRadius.zero,
    child: ClipRRect(
      borderRadius: BorderRadius.zero,
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(color: Colors.white,boxShadow: [BoxShadow(color: Color(0x142E3790),blurRadius: 20,offset: Offset(0, 6))]),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16,vertical: 14),
              child: Row(
                children: [
                  SvgPicture.asset("assets/svg/mic_card.svg",height: 48,),
                  const SizedBox(width: 14,),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr("Shift check-in"),style: AppText.title(context, weight: FontWeight.w700),),
                        const SizedBox(height: 2,),
                        Text(tr("Speak in Hindi or English"),style: AppText.small(context),),
                      ],
                    ),
                  ),
                  SvgPicture.asset("assets/svg/ic_chevron.svg",height: 20,),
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
  bool old = ci != null && ServerClock.now().difference(ci.time) >= RoutingEngine.shiftLength;
  List<MapEntry<String, int>> blood = ci == null ? [] : ci.bloodUnits.entries.toList();
  blood.sort((a, b) => b.value.compareTo(a.value));
  String gap = [if(missing.isNotEmpty) trf("No {0}", [tr(missing.first)]), if(no > 1) trf("{0} more missing", [no - 1]), if(blank > 0) trf("{0} not said", [blank])].join(" · ");
  // plain-text status: full beats everything, then whether this shift has checked in at all
  String status = isFull ? "Full" : (ci == null ? "No check-in" : (old ? "Check-in is old" : "Checked in"));
  Color statusColor = isFull ? const Color(0xFFC73E3E) : (ci == null || old ? const Color(0xFFB45309) : const Color(0xFF15803D));
  return Container(
    width: width,
    padding: const EdgeInsets.all(16),
    color: Colors.white,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 56,width: 56,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(child: CircularProgressIndicator(value: total == 0 ? 0 : yes / total,strokeWidth: 5,color: const Color(0xFF2E3790),backgroundColor: const Color(0xFFECEFFD),)),
                  Text(total == 0 ? "--" : "$yes/$total",style: AppText.small(context, color: const Color(0xFF1B1F4B),weight: FontWeight.w700),),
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
                      Expanded(child: Text(tr("Tonight"),style: AppText.title(context, weight: FontWeight.w700),)),
                      Text(tr(status),style: AppText.small(context, color: statusColor,weight: FontWeight.w700),),
                    ],
                  ),
                  const SizedBox(height: 2,),
                  Text(ci == null ? tr("No check-in this shift: you get no referrals") : "${DateFormat("HH:mm").format(ci.time)} · ${ci.by}${ci.source == "voice" ? " · ${tr("voice")}" : ""}",style: AppText.small(context),),
                  if(gap.isNotEmpty) const SizedBox(height: 2,),
                  if(gap.isNotEmpty) Text(gap,style: AppText.small(context, color: const Color(0xFFC73E3E),weight: FontWeight.w700),),
                ],
              ),
            ),
          ],
        ),
        if(ci != null) const SizedBox(height: 16,),
        if(ci != null) for(String g in Checklists.groups) _groupBar(context, g, ci),
        if(ci != null) const SizedBox(height: 4,),
        if(ci != null) _bloodStrip(context, blood, ci.nursesOnDuty),
      ],
    ),
  );
}

// one checklist group: name with its count, and the bar under it
Widget _groupBar(BuildContext context,String group,Checkin ci){
  List<String> ids = Checklists.items.where((i) => i.group == group).map((i) => i.id).toList();
  int total = ids.where((id) => ci.items.containsKey(id)).length;
  int yes = ids.where((id) => ci.items[id] == true).length;
  bool full = total > 0 && yes == total;
  Color bar = full ? const Color(0xFF2E3790) : const Color(0xFFC73E3E);
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(tr(group),style: AppText.small(context, color: const Color(0xFF1B1F4B)),),
            const SizedBox(width: 8,),
            Text("$yes/$total",style: AppText.small(context, color: bar,weight: FontWeight.w700),),
          ],
        ),
        const SizedBox(height: 6,),
        Container(
          height: 4,
          color: const Color(0xFFECEFFD),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(widthFactor: total == 0 ? 0 : yes / total,child: Container(color: bar,)),
        ),
      ],
    ),
  );
}

Widget _bloodStrip(BuildContext context,List<MapEntry<String, int>> blood,int nurses){
  String units = blood.isEmpty ? tr("none given") : blood.take(3).map((b) => "${b.key} ${b.value}").join(" · ");
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 10),
    color: const Color(0xFFF6F7FB),
    child: Row(
      children: [
        Expanded(child: Text("${tr("Blood units")}: $units",style: AppText.small(context, color: const Color(0xFF1B1F4B)),)),
        Text(trf("{0} nurses", [nurses]),style: AppText.small(context, color: const Color(0xFF2E3790),weight: FontWeight.w700),),
      ],
    ),
  );
}

// one switch, two sides: the coloured block slides to the side that is on (green taking mothers, red full)
Widget _fullSwitch(BuildContext context,bool isFull,VoidCallback onFull,VoidCallback onOpen){
  Color on = isFull ? const Color(0xFFC73E3E) : const Color(0xFF15803D);
  return Container(
    height: 56,
    padding: const EdgeInsets.all(4),
    color: Colors.white,
    child: Stack(
      children: [
        AnimatedAlign(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          alignment: isFull ? Alignment.centerRight : Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: 0.5,
            heightFactor: 1,
            child: AnimatedContainer(duration: const Duration(milliseconds: 220),color: on,),
          ),
        ),
        Row(
          children: [
            _switchSide(context, "Taking mothers", !isFull, isFull ? onOpen : null),
            _switchSide(context, "Full for 2 hours", isFull, isFull ? null : onFull),
          ],
        ),
      ],
    ),
  );
}

Widget _switchSide(BuildContext context,String label,bool selected,VoidCallback? onTap){
  return Expanded(
    child: InkWell(
      onTap: onTap,
      child: Center(
        child: Text(tr(label),style: AppText.body(context, color: selected ? Colors.white : const Color(0xFF6B7080),weight: FontWeight.w700),),
      ),
    ),
  );
}
Widget _confirmedTile(BuildContext context,ReferralCase c,DistrictData d,VoidCallback onTeam,VoidCallback onDischarge,void Function(String,String) onFeedback){
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    color: Colors.white,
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
                  Text("${c.id} · ${tr(c.emergency.label)}",style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
                  Text("${c.patient.bloodGroup ?? "?"} · ${trf("age {0}", [c.patient.age ?? "?"])}",style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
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
          color: const Color(0xFFF6F7FB),
          child: Text(trf("Ask the blood bank to hold 1 unit of {0}", [c.patient.bloodGroup ?? tr("her group")]),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
        ),
        if(c.status == CaseStatus.confirmed) const SizedBox(height: 12,),
        if(c.status == CaseStatus.confirmed) BigButton(label: "Team at the door",color: const Color(0xFFC73E3E),onTap: onTeam,),
        if(c.status == CaseStatus.closed) const SizedBox(height: 12,),
        if(c.status == CaseStatus.closed) BigButton(label: "Discharged",color: const Color(0xFF2E3790),onTap: onDischarge,),
        if(c.status == CaseStatus.discharged && c.feedback == null) const SizedBox(height: 10,),
        if(c.status == CaseStatus.discharged && c.feedback == null) Text(tr("Was the referral on time?"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
        if(c.status == CaseStatus.discharged && c.feedback == null) const SizedBox(height: 6,),
        if(c.status == CaseStatus.discharged && c.feedback == null) Wrap(spacing: 6,runSpacing: 6,children: [
          for(String a in ["1 On time", "2 Should have come earlier", "3 Could have been managed at the PHC"]) _feedbackChip(context, a, () => onFeedback(c.id, a)),
        ],),
        if(c.feedback != null) const SizedBox(height: 8,),
        if(c.feedback != null) Text(trf("Feedback sent: {0}", [tr(c.feedback ?? "")]),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
      ],
    ),
  );
}

Widget _feedbackChip(BuildContext context,String label,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.zero,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 9),
      decoration: BoxDecoration(color: const Color(0xFFFFFFFF),borderRadius: BorderRadius.zero,border: Border.all(color: const Color(0xFFD9DCEA))),
      child: Text(tr(label),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
    ),
  );
}
