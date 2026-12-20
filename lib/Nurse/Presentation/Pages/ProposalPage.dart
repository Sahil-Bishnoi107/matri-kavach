import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Common/Widgets/PageFrame.dart';
import 'package:matri_kavach/Referral/Domain/Checklists.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Nurse/Presentation/Pages/CaseStatusPage.dart';
import 'package:matri_kavach/Nurse/Presentation/Widgets/CancelReferralLink.dart';
import 'package:matri_kavach/Nurse/Presentation/Widgets/RouteMap.dart';
import 'package:matri_kavach/Referral/Domain/ReferralCase.dart';
import 'package:matri_kavach/Referral/Domain/RoutingEngine.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralBloc.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralEvents.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralStates.dart';

class ProposalPage extends StatefulWidget {
  final String caseId;
  const ProposalPage({super.key,required this.caseId});

  @override
  State<ProposalPage> createState() => _ProposalPageState();
}

class _ProposalPageState extends State<ProposalPage> {
  bool whyOpen = false;
  String? sentFor;
  bool cancelling = false;

  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    DistrictStates dState = BlocProvider.of<DistrictBloc>(context).state;
    String phc = dState is LoadedDistrictState ? dState.district.phc.name : "PHC";
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: BlocConsumer<ReferralBloc, ReferralStates>(
        listener: _onReferralState,
        builder: (context, state) {
          if (state is LoadedReferralState && state.byId(widget.caseId) != null) {
            ReferralCase c = state.byId(widget.caseId)!;
            Proposal p = c.proposal!;
            return PageFrame(
              title: "",
              largeTitle: true,
              topNote: "${c.id} · ${tr(c.emergency.label)} · ${c.patient.bloodGroup ?? tr("blood group unknown")}",
              bottom: Row(
                children: [
                  Expanded(flex: 2,child: BigButton(label: "Change",color: const Color(0xFF2E3790),outlined: true,onTap: p.proposed == null ? null : _onChange,)),
                  SizedBox(width: width*0.03,),
                  Expanded(flex: 3,child: BigButton(label: "Send referral",color: const Color(0xFFC73E3E),trailingSvg: "assets/svg/ic_arrow_white.svg",onTap: sentFor != null || (p.proposed == null && p.fallback == null) ? null : _onSend,)),
                ],
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: width*0.05),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: height*0.012,),
                    if(p.proposed != null) _proposedCard(height, width, context, p.proposed!, c, phc),
                    if(p.proposed == null && p.fallback != null) _fallbackCard(width, context, p.fallback!),
                    if(p.proposed != null) SizedBox(height: height*0.033,),
                    if(p.proposed != null) _whyHeader(context, c.emergency.requires.length, whyOpen, _onToggleWhy),
                    if(p.proposed != null && whyOpen) _whyGrid(width, context, c.emergency.requires),
                    SizedBox(height: height*0.033,),
                    if(p.backup != null || p.skipped.isNotEmpty) _sectionLabel(context, "ALSO ASKED"),
                    if(p.backup != null) _smallHospital(context, "Backup · asked at the same time", p.backup!),
                    for(FacilityStatus s in p.skipped) _skippedRow(context, s, c.patient.bloodGroup),
                    SizedBox(height: height*0.02,),
                    _rulesNote(context),
                    SizedBox(height: height*0.01,),
                    CancelReferralLink(sent: false,onConfirm: _onCancel,),
                    SizedBox(height: height*0.01,),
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

  void _onToggleWhy(){
    setState(() {whyOpen = !whyOpen;});
  }

  void _onChange(){
    BlocProvider.of<ReferralBloc>(context).add(ChangeProposalEvent(caseId: widget.caseId));
  }

  // not sent yet, so nobody was asked: drop it, and go back home only once the server has really cancelled it
  void _onCancel(){
    setState(() {cancelling = true;});
    BlocProvider.of<ReferralBloc>(context).add(CancelCaseEvent(caseId: widget.caseId));
  }

  // the server checks the hospitals again before sending; the page moves on only once the case is really sent
  void _onSend(){
    ReferralStates st = BlocProvider.of<ReferralBloc>(context).state;
    if(st is! LoadedReferralState || st.byId(widget.caseId) == null){return;}
    setState(() {sentFor = _targetKey(st.byId(widget.caseId)!.proposal!);});
    BlocProvider.of<ReferralBloc>(context).add(SendCaseEvent(caseId: widget.caseId));
  }

  void _onReferralState(BuildContext context,ReferralStates state){
    if(cancelling && state is ActionDoneReferralState && state.action == "cancel" && state.caseId == widget.caseId){
      cancelling = false;
      Navigator.pop(context);
      return;
    }
    if(cancelling && state is ActionFailedReferralState && state.action == "cancel" && state.caseId == widget.caseId){
      setState(() {cancelling = false;});
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr("Not cancelled. The server refused it or could not be reached."))));
      return;
    }
    if(sentFor == null){return;}
    if(state is ErrorReferralState || (state is ActionFailedReferralState && state.action == "send")){
      setState(() {sentFor = null;});
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr("Could not send. Check the internet and try again."))));
      return;
    }
    if(state is! LoadedReferralState || state.byId(widget.caseId) == null){return;}
    ReferralCase c = state.byId(widget.caseId)!;
    if(c.status != CaseStatus.proposed){
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => CaseStatusPage(caseId: widget.caseId)));
      return;
    }
    if(_targetKey(c.proposal!) == sentFor){return;}
    setState(() {sentFor = null;});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr("Not sent: a hospital changed since this proposal. Check the new proposal and send again."))));
  }
}

String _targetKey(Proposal p){
  return "${p.proposed?.facility.id}|${p.backup?.facility.id}|${p.fallback?.facility.id}";
}

Widget _proposedCard(double height,double width,BuildContext context,FacilityStatus s,ReferralCase c,String phc){
  String check = s.checkin == null ? tr("No check-in this shift") : trf("Ready for her · checked in {0} by {1}", [DateFormat("HH:mm").format(s.checkin!.time), s.checkin!.by]);
  int units = c.patient.bloodGroup == null || s.checkin == null ? 0 : (s.checkin!.bloodUnits[c.patient.bloodGroup] ?? 0);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(tr("Best match tonight"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 14)),),
      Text(tr(s.facility.name),maxLines: 2,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.outfit,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 34),height: 1.12,letterSpacing: -0.6),),
      const SizedBox(height: 6,),
      Row(
        children: [
          Container(height: 10,width: 10,color: const Color(0xFF16A34A),),
          const SizedBox(width: 8,),
          Expanded(child: Text(tr(check),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF15803D),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 14)),)),
        ],
      ),
      SizedBox(height: height*0.035,),
      Row(
        children: [
          _metric(context, "${s.eta}", " min", "by ambulance", false),
          _metric(context, s.facility.km.toStringAsFixed(0), " km", trf("from {0}", [phc]), true),
          _metric(context, units > 0 ? "$units" : (c.patient.bloodGroup ?? "?"), "", units > 0 ? trf("{0} units in stock", [c.patient.bloodGroup]) : "blood group", true),
        ],
      ),
      SizedBox(height: height*0.03,),
      RouteMap(from: phc,eta: s.eta,),
      const SizedBox(height: 10,),
      Text(tr("Not yet confirmed for this case. The hospital must say yes."),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13),height: 1.4),),
    ],
  );
}

Widget _metric(BuildContext context,String value,String unit,String label,bool divider){
  return Expanded(
    child: Container(
      padding: EdgeInsets.only(left: divider ? 14 : 0),
      decoration: BoxDecoration(border: divider ? const Border(left: BorderSide(color: Color(0xFFE3E6F0))) : null),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(TextSpan(children: [
            TextSpan(text: value,style: TextStyle(fontFamily: Fonts.outfit,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 30),letterSpacing: -0.5),),
            TextSpan(text: unit,style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 14)),),
          ])),
          Text(tr(label),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),),
        ],
      ),
    ),
  );
}
Widget _fallbackCard(double width,BuildContext context,FacilityStatus s){
  return Container(
    width: width,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFFFFE9E9),borderRadius: BorderRadius.zero,border: Border.all(color: const Color(0xFFF5C2C2))),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr("Nobody is ready tonight"),style: TextStyle(fontFamily: Fonts.outfit,color: const Color(0xFFC73E3E),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 18)),),
        const SizedBox(height: 6,),
        Text(trf("Fallback: {0} (medical college), {1} min. It must say yes too. Sending also alerts the district officer with the case ID only.", [s.facility.name, s.eta]),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFFC73E3E),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13),height: 1.4),),
      ],
    ),
  );
}

Widget _sectionLabel(BuildContext context,String title){
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.only(bottom: 12),
    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFE3E6F0)))),
    child: Text(tr(title),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12),letterSpacing: 1.2),),
  );
}

Widget _whyHeader(BuildContext context,int needs,bool open,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.only(bottom: 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFE3E6F0)))),
      child: Row(
        children: [
          Expanded(child: Text(tr("WHY THIS HOSPITAL"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12),letterSpacing: 1.2),)),
          Text(trf("All {0} needs ready", [needs]),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF15803D),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
          const SizedBox(width: 8,),
          Icon(open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,color: const Color(0xFF6B7080),size: Responsive.icon(context, 18),),
        ],
      ),
    ),
  );
}

Widget _whyGrid(double width,BuildContext context,List<String> needs){
  return Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Wrap(
      spacing: 12,
      children: [
        for(String id in needs) SizedBox(
          width: (width*0.9 - 12) / 2,height: 34,
          child: Row(
            children: [
              Container(height: 16,width: 16,color: const Color(0xFF15803D),child: const Icon(Icons.check_rounded,color: Colors.white,size: 13,),),
              const SizedBox(width: 8,),
              Expanded(child: Text(tr(Checklists.item(id).short),maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 14)),)),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _smallHospital(BuildContext context,String label,FacilityStatus s){
  return Container(
    height: 58,
    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFEDEFF5)))),
    child: Row(
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(s.facility.name),maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 16)),),
              Text(tr(label),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
            ],
          ),
        ),
        Text(trf("{0} min", [s.eta]),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
      ],
    ),
  );
}

Widget _skippedRow(BuildContext context,FacilityStatus s,String? bloodGroup){
  return Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    constraints: const BoxConstraints(minHeight: 58),
    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFEDEFF5)))),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(s.facility.name),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 16)),),
              Text("${tr("Skipped")} · ${s.reason(bloodGroup)}",style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFFC73E3E),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
            ],
          ),
        ),
        const SizedBox(width: 8,),
        Text(trf("{0} min", [s.eta]),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF9096AD),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
      ],
    ),
  );
}

Widget _rulesNote(BuildContext context){
  return Text(tr("Chosen by fixed rules from the doctor-signed checklist. No AI picks the hospital. Every choice is logged."),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 12),height: 1.4),);
}
