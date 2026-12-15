import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:matri_kavach/Common/Widgets/PageFrame.dart';
import 'package:matri_kavach/Common/Widgets/PaintedBackground.dart';
import 'package:matri_kavach/Common/Widgets/RouteProgress.dart';
import 'package:matri_kavach/Common/Widgets/StatusPill.dart';
import 'package:matri_kavach/District/Domain/Checkin.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/District/Domain/Facility.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Nurse/Presentation/Pages/CaseStatusPage.dart';
import 'package:matri_kavach/Nurse/Presentation/Pages/PickEmergencyPage.dart';
import 'package:matri_kavach/Referral/Domain/ReferralCase.dart';
import 'package:matri_kavach/Referral/Domain/RoutingEngine.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralBloc.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralStates.dart';

class NurseHomePage extends StatefulWidget {
  const NurseHomePage({super.key});

  @override
  State<NurseHomePage> createState() => _NurseHomePageState();
}

class _NurseHomePageState extends State<NurseHomePage> {
  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: BlocBuilder<DistrictBloc, DistrictStates>(
        builder: (context, dState) {
          if (dState is LoadedDistrictState) {
            DistrictData d = dState.district;
            return PageFrame(
              title: "Sister ${d.phc.nurse}",
              subtitle: "${d.phc.name} · night shift",
              kicker: _greeting(),
              largeTitle: true,
              showSwitch: false,
              background: const PaintedBackground(kind: "hills",),
              child: BlocBuilder<ReferralBloc, ReferralStates>(
                builder: (context, rState) {
                  List<ReferralCase> cases = rState is LoadedReferralState ? rState.cases : [];
                  DateTime now = rState is LoadedReferralState ? rState.now : DateTime.now();
                  int open = cases.where((c) => c.isOpen).length;
                  return SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: width*0.04),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: width*0.14,),
                        _emergencyCard(context, _onNewEmergency),
                        SizedBox(height: height*0.026,),
                        _sectionHeader(context, "On the way", cases.isEmpty ? "" : "$open open"),
                        SizedBox(height: height*0.012,),
                        if(cases.isEmpty) _emptyCases(context),
                        for(ReferralCase c in cases.reversed) _caseTile(height, context, c, d, now, () => _openCase(c.id)),
                        SizedBox(height: height*0.014,),
                        _sectionHeader(context, "Hospitals tonight", "${RoutingEngine.readyCount(d.facilities, d.checkins, d.fullAt, now)} ready"),
                        SizedBox(height: height*0.012,),
                        _hospitalGrid(width, context, d, now),
                        SizedBox(height: height*0.03,),
                      ],
                    ),
                  );
                },
              ),
            );
          }
          return const Center(child: Text("Failed to load district"));
        },
      ),
    );
  }

  void _onNewEmergency(){
    Navigator.push(context, MaterialPageRoute(builder: (_) => const PickEmergencyPage()));
  }

  void _openCase(String caseId){
    Navigator.push(context, MaterialPageRoute(builder: (_) => CaseStatusPage(caseId: caseId)));
  }
}

String _greeting(){
  int h = DateTime.now().hour;
  if(h < 12){return "Good morning";}
  if(h < 17){return "Good afternoon";}
  return "Good evening";
}

Widget _emergencyCard(BuildContext context,VoidCallback onTap){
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
            const Positioned.fill(child: PaintedBackground(kind: "crosses",color: Colors.white,)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16,vertical: 18),
              child: Row(
                children: [
                  SvgPicture.asset("assets/svg/new_emergency.svg",height: 52,),
                  const SizedBox(width: 14,),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("New emergency",style: TextStyle(fontFamily: Fonts.urbanist,color: Colors.white,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 19)),),
                        const SizedBox(height: 3,),
                        Text("Find the nearest hospital ready for her",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFCDEBD6),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _sectionHeader(BuildContext context,String title,String trailing){
  return Row(
    children: [
      Expanded(child: Text(title,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 17)),)),
      Text(trailing,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
    ],
  );
}

Widget _emptyCases(BuildContext context){
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
    child: Row(
      children: [
        SvgPicture.asset("assets/svg/ws_ambulance.svg",height: 44,),
        const SizedBox(width: 12,),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("No mothers on the way",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
              Text("Referrals you send tonight show up here.",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _caseTile(double height,BuildContext context,ReferralCase c,DistrictData d,DateTime now,VoidCallback onTap){
  String target = c.confirmedId ?? c.primaryId ?? c.proposal?.proposed?.facility.id ?? "";
  Facility? f = target.isNotEmpty ? d.facility(target) : null;
  int eta = f != null ? RoutingEngine.eta(f.km) : 0;
  double progress = 0;
  if(f != null && c.sentAt != null){progress = now.difference(c.sentAt!).inSeconds / (eta * 60);}
  return Padding(
    padding: EdgeInsets.only(bottom: height*0.012),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
        child: Column(
          children: [
            Row(
              children: [
                SvgPicture.asset(c.emergency.svg,height: 44,),
                const SizedBox(width: 12,),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("${c.patient.name} · ${c.patient.bloodGroup ?? "?"}",maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
                      const SizedBox(height: 2,),
                      Text("${c.emergency.label} · ${c.id}",maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
                    ],
                  ),
                ),
                const SizedBox(width: 8,),
                c.isWaiting && c.deadline != null ? _waitingChip(context, c.deadline!.difference(now).inSeconds) : StatusPill(status: c.status),
              ],
            ),
            if(f != null && c.sentAt != null && c.isOpen) const SizedBox(height: 14,),
            if(f != null && c.sentAt != null && c.isOpen) RouteProgress(progress: progress.clamp(0.04, 0.96),from: d.phc.name,to: "${f.name} · $eta min",),
          ],
        ),
      ),
    ),
  );
}

Widget _waitingChip(BuildContext context,int secondsLeft){
  int left = secondsLeft < 0 ? 0 : secondsLeft;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8,vertical: 5),
    decoration: BoxDecoration(color: const Color(0xFFFFFAEB),borderRadius: BorderRadius.circular(6)),
    child: Text("Waiting ${left ~/ 60}:${(left % 60).toString().padLeft(2, "0")}",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFB54708),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
  );
}

Widget _hospitalGrid(double width,BuildContext context,DistrictData d,DateTime now){
  List<Facility> hospitals = d.facilities.where((f) => f.isHospital).toList();
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for(int i = 0; i < hospitals.length; i++) ...[
        if(i > 0) SizedBox(width: width*0.02,),
        _hospitalCard(context, hospitals[i], d.checkins[hospitals[i].id], d.fullAt[hospitals[i].id], now),
      ],
    ],
  );
}

Widget _hospitalCard(BuildContext context,Facility f,Checkin? c,DateTime? fullAt,DateTime now){
  bool fresh = c != null && now.difference(c.time) < RoutingEngine.shiftLength;
  bool isFull = fullAt != null && now.difference(fullAt) < RoutingEngine.fullLength;
  bool ok = fresh && !isFull;
  int yes = c == null ? 0 : c.items.values.where((v) => v == true).length;
  double share = c == null || c.items.isEmpty ? 0 : yes / c.items.length;
  Color main = ok ? const Color(0xFF15803D) : const Color(0xFFD97706);
  String label = isFull ? "Full" : (!fresh ? "No check-in" : "Checked in");
  return Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10,vertical: 12),
      decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text("${f.km.toStringAsFixed(0)} km",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),)),
              Container(height: 8,width: 8,decoration: BoxDecoration(color: main,shape: BoxShape.circle),),
            ],
          ),
          const SizedBox(height: 8,),
          Text(f.name,maxLines: 2,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 14),height: 1.15),),
          const SizedBox(height: 8,),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(value: share,minHeight: 4,color: main,backgroundColor: ok ? const Color(0xFFE8F5EC) : const Color(0xFFFEF3C7),),
          ),
          const SizedBox(height: 8,),
          Text(label,style: TextStyle(fontFamily: Fonts.urbanist,color: ok ? const Color(0xFF15803D) : const Color(0xFFB45309),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
        ],
      ),
    ),
  );
}
