import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Common/Widgets/PageFrame.dart';
import 'package:matri_kavach/Common/Widgets/PaintedBackground.dart';
import 'package:matri_kavach/Common/Widgets/StatusPill.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Nurse/Presentation/Pages/CaseStatusPage.dart';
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
  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    DistrictStates dState = BlocProvider.of<DistrictBloc>(context).state;
    String phc = dState is LoadedDistrictState ? dState.district.phc.name : "PHC";
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: BlocBuilder<ReferralBloc, ReferralStates>(
        builder: (context, state) {
          if (state is LoadedReferralState && state.byId(widget.caseId) != null) {
            ReferralCase c = state.byId(widget.caseId)!;
            Proposal p = c.proposal!;
            return PageFrame(
              title: "Proposed hospital",
              subtitle: "${c.id} · ${c.emergency.label} · ${c.patient.bloodGroup ?? "blood group unknown"}",
              background: const PaintedBackground(kind: "contours",bandHeight: 130,),
              bottom: Row(
                children: [
                  Expanded(flex: 2,child: BigButton(label: "Change",color: const Color(0xFF1D2939),outlined: true,onTap: p.proposed == null ? null : _onChange,)),
                  SizedBox(width: width*0.03,),
                  Expanded(flex: 3,child: BigButton(label: "Send referral",color: const Color(0xFF15803D),svg: "assets/svg/ic_send.svg",onTap: p.proposed == null && p.fallback == null ? null : _onSend,)),
                ],
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: width*0.04),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: height*0.02,),
                    if(p.proposed != null) _proposedCard(height, width, context, p.proposed!, c, phc),
                    if(p.proposed == null && p.fallback != null) _fallbackCard(width, context, p.fallback!),
                    if(p.backup != null) SizedBox(height: height*0.012,),
                    if(p.backup != null) _smallHospital(context, "Backup, asked at the same time", p.backup!),
                    SizedBox(height: height*0.022,),
                    if(p.skipped.isNotEmpty) Text("Skipped, and why",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
                    if(p.skipped.isNotEmpty) SizedBox(height: height*0.008,),
                    for(FacilityStatus s in p.skipped) _skippedRow(context, s, c.patient.bloodGroup),
                    SizedBox(height: height*0.012,),
                    _rulesNote(context),
                    SizedBox(height: height*0.02,),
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

  void _onChange(){
    BlocProvider.of<ReferralBloc>(context).add(ChangeProposalEvent(caseId: widget.caseId));
  }

  void _onSend(){
    BlocProvider.of<ReferralBloc>(context).add(SendCaseEvent(caseId: widget.caseId));
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => CaseStatusPage(caseId: widget.caseId)));
  }
}

Widget _proposedCard(double height,double width,BuildContext context,FacilityStatus s,ReferralCase c,String phc){
  String check = s.checkin == null ? "No check-in this shift." : "Checked in ${DateFormat("HH:mm").format(s.checkin!.time)} by ${s.checkin!.by}.";
  int units = c.patient.bloodGroup == null || s.checkin == null ? 0 : (s.checkin!.bloodUnits[c.patient.bloodGroup] ?? 0);
  return Container(
    width: width,
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),child: RouteMap(from: phc,eta: s.eta,)),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.facility.name,maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 20)),),
                        Text("Nearest hospital ready for ${c.emergency.label.toLowerCase()}",maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8,),
                  StatusPill(status: s.status),
                ],
              ),
              const SizedBox(height: 12,),
              Row(
                children: [
                  _metric(context, "${s.eta}", "min away"),
                  SizedBox(width: width*0.02,),
                  _metric(context, s.facility.km.toStringAsFixed(0), "km"),
                  SizedBox(width: width*0.02,),
                  _metric(context, units > 0 ? "$units" : (c.patient.bloodGroup ?? "?"), units > 0 ? "${c.patient.bloodGroup} units" : "blood group"),
                ],
              ),
              const SizedBox(height: 12,),
              Text("$check Not yet confirmed for this case.",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF475467),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13),height: 1.4),),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _metric(BuildContext context,String value,String label){
  return Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(color: const Color(0xFFF5F7FA),borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          Text(value,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 18)),),
          Text(label,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 12)),),
        ],
      ),
    ),
  );
}

Widget _fallbackCard(double width,BuildContext context,FacilityStatus s){
  return Container(
    width: width,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFFFEF3F2),borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFFECDCA))),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Nobody is ready tonight",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFB42318),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 18)),),
        const SizedBox(height: 6,),
        Text("Fallback: ${s.facility.name} (medical college), ${s.eta} min. It must say yes too. Sending also alerts the district officer with the case ID only.",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF912018),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13),height: 1.4),),
      ],
    ),
  );
}

Widget _smallHospital(BuildContext context,String label,FacilityStatus s){
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14,vertical: 12),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),),
              Text(s.facility.name,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
            ],
          ),
        ),
        Text("${s.eta} min · ${s.facility.km.toStringAsFixed(0)} km",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF475467),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
      ],
    ),
  );
}

Widget _skippedRow(BuildContext context,FacilityStatus s,String? bloodGroup){
  return Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 14,vertical: 12),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("${s.facility.name} · ${s.eta} min",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
              Text(s.reason(bloodGroup),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFB42318),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
            ],
          ),
        ),
        const SizedBox(width: 8,),
        StatusPill(status: s.status),
      ],
    ),
  );
}

Widget _rulesNote(BuildContext context){
  return Text("Chosen by fixed rules from the doctor-signed checklist. No AI picks the hospital. Every choice is logged.",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 12),height: 1.4),);
}
