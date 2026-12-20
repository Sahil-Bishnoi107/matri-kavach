import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:matri_kavach/Common/Widgets/StatusPill.dart';
import 'package:matri_kavach/Common/Widgets/PageFrame.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Nurse/Presentation/Widgets/ArrivalOutcomeCard.dart';
import 'package:matri_kavach/Nurse/Presentation/Widgets/CancelReferralLink.dart';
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
      backgroundColor: const Color(0xFFFFFFFF),
      body: BlocConsumer<ReferralBloc, ReferralStates>(
        listener: _onReferralState,
        builder: (context, state) {
          if (state is LoadedReferralState && state.byId(widget.caseId) != null && dState is LoadedDistrictState) {
            ReferralCase c = state.byId(widget.caseId)!;
            DistrictData d = dState.district;
            bool done = c.status == CaseStatus.closed || c.status == CaseStatus.discharged || c.status == CaseStatus.notArrived || c.status == CaseStatus.transferred || c.status == CaseStatus.cancelled;
            return PageFrame(
              title: "${c.patient.name} · ${c.patient.bloodGroup ?? "?"}",
              subtitle: tr(c.emergency.label),
              topNote: c.id,
              largeTitle: true,
              child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(horizontal: width*0.05),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: height*0.022,),
                          if(c.rerouted && c.isWaiting) _rerouteBanner(context, d.facility(c.primaryId!).name),
                          if(c.rerouted && c.isWaiting) SizedBox(height: height*0.012,),
                          if(c.isWaiting && c.deadline != null) _waitingCard(height, width, context, c, d, state.now),
                          if(c.isWaiting && c.stage == "choose") _chooseCard(context, c, d, _onChoose),
                          if(c.isWaiting && c.deadline == null && c.stage != "choose") _districtCard(context, c),
                          if(c.status == CaseStatus.confirmed || c.status == CaseStatus.teamReady) _confirmedCard(height, width, context, c, d),
                          if(done) _closedCard(context, c, d),
                          if(c.isWaiting) SizedBox(height: height*0.026,),
                          if(c.isWaiting) _askedTitle(context, "HOSPITALS ASKED"),
                          if(c.isWaiting) Container(
                            decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero,border: Border.all(color: const Color(0xFFD9DCEA))),
                            child: Column(
                              children: [
                                if(c.primaryId != null) _askedRow(context, d.facility(c.primaryId!).name, c.status == CaseStatus.escalated ? "Fallback" : "First choice", false, c.backupId == null),
                                if(c.backupId != null) _askedRow(context, d.facility(c.backupId!).name, "Backup", c.backupHeld, true),
                              ],
                            ),
                          ),
                          if(c.canCancel) CancelReferralLink(sent: c.isWaiting,onConfirm: _onCancel,),
                          SizedBox(height: height*0.015,),
                          if(c.ambulanceId != null && c.status != CaseStatus.cancelled) _ambulanceRow(context, d.ambulances.firstWhere((a) => a.id == c.ambulanceId).name, d.phc.name, c.sentAt),
                          if(c.status == CaseStatus.confirmed || c.status == CaseStatus.teamReady) SizedBox(height: height*0.015,),
                          if(c.status == CaseStatus.confirmed || c.status == CaseStatus.teamReady) ArrivalOutcomeCard(emergency: c.emergency,onSubmit: _onSubmitArrival,),
                          SizedBox(height: height*0.026,),
                          _askedTitle(context, "TIMELINE"),
                          _timelinePreview(context, c, () => _openTimeline(c.id)),
                          SizedBox(height: height*0.03,),
                        ],
                      ),
                    ),
            );
          }
          return const Center(child: CircularProgressIndicator(color: Color(0xFF2E3790)));
        },
      ),
    );
  }

  void _openTimeline(String caseId){
    Navigator.push(context, MaterialPageRoute(builder: (_) => TimelinePage(caseId: caseId)));
  }

  void _onCancel(){
    BlocProvider.of<ReferralBloc>(context).add(CancelCaseEvent(caseId: widget.caseId));
  }

  void _onChoose(String facilityId){
    BlocProvider.of<ReferralBloc>(context).add(ChooseHospitalEvent(caseId: widget.caseId,facilityId: facilityId));
  }

  void _onReferralState(BuildContext context,ReferralStates state){
    if(state is ActionFailedReferralState && state.caseId == widget.caseId){
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(state.action == "cancel" ? "Not cancelled. The server refused it or could not be reached." : "Not saved. Check the internet and try again."))));
    }
  }

  void _onSubmitArrival(int arrival,bool? everythingReady,String? missingItem,String? outcome){
    BlocProvider.of<ReferralBloc>(context).add(CloseCaseEvent(caseId: widget.caseId,arrival: arrival,everythingReady: everythingReady,missingItem: missingItem,outcome: outcome));
  }
}


Widget _rerouteBanner(BuildContext context,String hospital){
  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero,border: Border.all(color: const Color(0xFFD9DCEA))),
    child: Row(
      children: [
        SvgPicture.asset("assets/svg/pin.svg",height: 26,),
        const SizedBox(width: 10,),
        Expanded(child: Text(trf("Rerouted: now asking {0}. The new route shows on the ambulance phone.", [hospital]),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),)),
      ],
    ),
  );
}

Widget _waitingCard(double height,double width,BuildContext context,ReferralCase c,DistrictData d,DateTime now){
  int total = c.stage == "call" ? 60 : 120;
  int left = c.deadline!.difference(now).inSeconds.clamp(0, total);
  String mmss = "${(left ~/ 60)}:${(left % 60).toString().padLeft(2, "0")}";
  bool calling = c.stage == "call";
  return Container(
    width: width,
    decoration: BoxDecoration(color: Colors.white,border: Border.all(color: const Color(0xFFD9DCEA))),
    child: Stack(
      children: [
        Positioned(right: 0,bottom: 0,child: SvgPicture.asset("assets/svg/wait_shapes.svg",height: 120,)),
        Padding(
          padding: const EdgeInsets.all(16),
          child: _waitingRow(context, c, d, left, total, mmss, calling),
        ),
      ],
    ),
  );
}

Widget _waitingRow(BuildContext context,ReferralCase c,DistrictData d,int left,int total,String mmss,bool calling){
  return Row(
      children: [
        SizedBox(
          height: 76,width: 76,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(child: CircularProgressIndicator(value: left / total,strokeWidth: 7,color: const Color(0xFFFF6B6B),backgroundColor: const Color(0xFFE3E6F0),)),
              Text(tr(mmss),style: TextStyle(fontFamily: Fonts.outfit,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 19)),),
            ],
          ),
        ),
        const SizedBox(width: 14,),
        SizedBox(
          width: MediaQuery.of(context).size.width*0.49,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(calling ? tr("Calling the labour room") : tr("Waiting for the hospital's yes"),style: TextStyle(fontFamily: Fonts.nunito,color: calling ? const Color(0xFFC73E3E) : const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15),height: 1.2),),
              const SizedBox(height: 4,),
              Text(calling ? trf("No reply in 2:00. One more minute for {0}, then the next ready hospital is asked.", [d.facility(c.primaryId!).name]) : tr(c.ambulanceId != null ? "An ambulance is assigned. With no reply in 3:00 the next ready hospital is asked." : "No ambulance is assigned: call 108 control. With no reply in 3:00 the next ready hospital is asked."),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 12),height: 1.35),),
            ],
          ),
        ),
      ],
  );
}
// the first choice is slower than the held backup: both are held and the nurse picks one
Widget _chooseCard(BuildContext context,ReferralCase c,DistrictData d,void Function(String) onChoose){
  return Container(
    padding: const EdgeInsets.all(16),
    color: Colors.white,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr("Choose the hospital"),style: TextStyle(fontFamily: Fonts.outfit,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 18)),),
        const SizedBox(height: 4,),
        Text(tr("Both said yes. The first choice is slower. Compare and pick one; the other is released."),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13),height: 1.35),),
        const SizedBox(height: 12,),
        _chooseRow(context, d, c.primaryId!, c.readyInMin, onChoose),
        if(c.backupId != null) const SizedBox(height: 8,),
        if(c.backupId != null) _chooseRow(context, d, c.backupId!, c.backupMinutes, onChoose),
      ],
    ),
  );
}

Widget _chooseRow(BuildContext context,DistrictData d,String facilityId,int? readyIn,void Function(String) onChoose){
  int drive = RoutingEngine.eta(d.facility(facilityId).km);
  int treat = readyIn != null && readyIn > drive ? readyIn : drive;
  return InkWell(
    onTap: () => onChoose(facilityId),
    child: Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 14,vertical: 10),
      color: const Color(0xFFECEFFD),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr(d.facility(facilityId).name),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
                Text("${trf("Drive {0} min", [drive])} · ${readyIn != null ? trf("ready in {0} min", [readyIn]) : tr("ready now")} · ${trf("treated in about {0} min", [treat])}",style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 12)),),
              ],
            ),
          ),
          Text(tr("Choose"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 14)),),
        ],
      ),
    ),
  );
}

Widget _districtCard(BuildContext context,ReferralCase c){
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: const Color(0xFFFFE9E9),borderRadius: BorderRadius.zero,border: Border.all(color: const Color(0xFFF5C2C2))),
    child: Text(trf("Fallback said no. Call the district officer and doctors now about case {0}.", [c.id]),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFFC73E3E),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13),height: 1.4),),
  );
}

Widget _confirmedCard(double height,double width,BuildContext context,ReferralCase c,DistrictData d){
  String name = d.facility(c.confirmedId!).name;
  DateTime expected = (c.sentAt ?? c.confirmedAt!).add(Duration(minutes: RoutingEngine.eta(d.facility(c.confirmedId!).km)));
  bool team = c.status == CaseStatus.teamReady;
  return ClipRRect(
    borderRadius: BorderRadius.zero,
    child: Container(
      width: width,
      color: const Color(0xFF2E3790),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SvgPicture.asset("assets/svg/ic_check.svg",height: 32,),
                    const SizedBox(width: 10,),
                    Expanded(child: Text("$name: ${c.readyInMin != null ? trf("ready in {0} min", [c.readyInMin]) : tr("all ready")}",style: TextStyle(fontFamily: Fonts.outfit,color: Colors.white,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 18)),)),
                  ],
                ),
                const SizedBox(height: 10,),
                Text(trf("Expected about {0}", [DateFormat("HH:mm").format(expected)]),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFFC9D0F5),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 14)),),
                const SizedBox(height: 10,),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10,vertical: 6),
                  decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero),
                  child: Text(team ? tr("Team at the door") : tr("Team getting ready"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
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
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero,border: Border.all(color: const Color(0xFFD9DCEA))),
    child: Row(
      children: [
        SvgPicture.asset("assets/svg/ic_check.svg",height: 32,),
        const SizedBox(width: 12,),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(c.status == CaseStatus.cancelled ? "Referral cancelled" : "Loop closed"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 16)),),
              Text("$where${c.outcome != null ? " · ${tr(c.outcome ?? "")}" : ""}${c.readyOnArrival == "no" ? " · ${tr("mismatch recorded")}" : ""}${c.readyOnArrival == "unknown" ? " · ${tr("readiness not checked")}" : ""}",style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
            ],
          ),
        ),
        StatusPill(status: c.status),
      ],
    ),
  );
}

Widget _askedTitle(BuildContext context,String title){
  return Padding(
    padding: const EdgeInsets.only(left: 2,bottom: 8),
    child: Text(tr(title),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12),letterSpacing: 1.2),),
  );
}

Widget _askedRow(BuildContext context,String name,String tag,bool held,bool isLast){
  bool backup = tag == "Backup";
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14,vertical: 11),
    decoration: BoxDecoration(border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFE3E6F0)))),
    child: Row(
      children: [
        SvgPicture.asset("assets/svg/hospital.svg",height: 52,),
        const SizedBox(width: 12,),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(name),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
              Text(held ? tr("Said ready · held until the nearer one answers") : tr("Waiting for reply"),style: TextStyle(fontFamily: Fonts.nunito,color: held ? const Color(0xFF2E3790) : const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8,vertical: 4),
          decoration: BoxDecoration(color: backup ? const Color(0xFFF6F7FB) : const Color(0xFFECEFFD),borderRadius: BorderRadius.zero),
          child: Text(tr(tag),style: TextStyle(fontFamily: Fonts.nunito,color: backup ? const Color(0xFF6B7080) : const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
        ),
      ],
    ),
  );
}

Widget _ambulanceRow(BuildContext context,String ambulance,String phc,DateTime? sentAt){
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14,vertical: 12),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero,border: Border.all(color: const Color(0xFFD9DCEA))),
    child: Row(
      children: [
        SvgPicture.asset("assets/svg/ws_ambulance.svg",height: 40,),
        const SizedBox(width: 12,),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(ambulance),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
              Text("${trf("Coming to {0}", [phc])}${sentAt != null ? " · ${trf("sent at {0}", [DateFormat("HH:mm").format(sentAt)])}" : ""}",style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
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
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero,border: Border.all(color: const Color(0xFFD9DCEA))),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Spacer(),
            InkWell(onTap: onTap,child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(trf("See all {0}", [c.events.length]),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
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
            Container(height: 12,width: 12,color: isFirst ? const Color(0xFF2E3790) : const Color(0xFF9096AD),),
            if(!isLast) Expanded(child: Container(width: 2,color: const Color(0xFFD9DCEA),)),
          ],
        ),
        const SizedBox(width: 12,),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(DateFormat("HH:mm").format(e.time),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
                Text(tr(e.text),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: isFirst ? FontWeight.w700 : FontWeight.w500,fontSize: Responsive.font(context, 14),height: 1.35),),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
