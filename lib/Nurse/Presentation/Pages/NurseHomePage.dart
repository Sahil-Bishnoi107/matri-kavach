import 'package:flutter/material.dart';
import 'package:matri_kavach/Helpers/ServerClock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/Auth/Presentation/Widgets/SignOutButton.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:matri_kavach/Call/Presentation/Widgets/CallButton.dart';
import 'package:matri_kavach/Call/Presentation/Widgets/CallScope.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Common/Widgets/RouteProgress.dart';
import 'package:matri_kavach/Common/Widgets/StatusPill.dart';
import 'package:matri_kavach/District/Domain/Checkin.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/District/Domain/Facility.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Language/Presentation/Widgets/LangSwitch.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Nurse/Presentation/Pages/CaseStatusPage.dart';
import 'package:matri_kavach/Nurse/Presentation/Pages/ProposalPage.dart';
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
  String? openId;

  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    return CallScope(
      party: "nurse",
      child: Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: BlocBuilder<DistrictBloc, DistrictStates>(
        builder: (context, dState) {
          if (dState is LoadedDistrictState) {
            DistrictData d = dState.district;
            return BlocBuilder<ReferralBloc, ReferralStates>(
              builder: (context, rState) {
                // only referrals still going: cancelled, closed and discharged ones leave the list
                List<ReferralCase> cases = rState is LoadedReferralState ? rState.cases.where((c) => c.isOpen).toList() : [];
                DateTime now = rState is LoadedReferralState ? rState.now : ServerClock.now();
                int open = cases.length;
                List<Facility> hospitals = d.facilities.where((f) => f.isHospital).toList();
                return SafeArea(
                  child: Column(
                    children: [
                      _header(width, context, d),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.symmetric(horizontal: width*0.05),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(height: height*0.028,),
                              _sectionLabel(context, "ON THE WAY", cases.isEmpty ? "" : trf("{0} OPEN", [open])),
                              const SizedBox(height: 10,),
                              if(cases.isEmpty) _emptyCases(context),
                              for(ReferralCase c in cases.reversed) _caseTile(height, context, c, d, now, () => _openCase(c.id)),
                              SizedBox(height: height*0.022,),
                              _sectionLabel(context, "HOSPITALS TONIGHT", trf("{0} checked in", [RoutingEngine.readyCount(d.facilities, d.checkins, d.fullAt, now)])),
                              const SizedBox(height: 10,),
                              Container(
                                color: Colors.white,
                                child: Column(
                                  children: [
                                    for(int i = 0; i < hospitals.length; i++) _hospitalRow(context, hospitals[i], d.checkins[hospitals[i].id], d.fullAt[hospitals[i].id], now, d.alwaysReady == hospitals[i].id, openId == hospitals[i].id, i < hospitals.length - 1, () => _onToggle(hospitals[i].id)),
                                  ],
                                ),
                              ),
                              SizedBox(height: height*0.03,),
                            ],
                          ),
                        ),
                      ),
                      const CallButton(party: "nurse",),
                      Container(
                        padding: EdgeInsets.fromLTRB(width*0.05, 14, width*0.05, 14),
                        decoration: const BoxDecoration(color: Colors.white,border: Border(top: BorderSide(color: Color(0xFFE3E6F0)))),
                        child: BigButton(label: "New emergency",color: const Color(0xFFC73E3E),icon: Icons.add_rounded,onTap: _onNewEmergency,),
                      ),
                    ],
                  ),
                );
              },
            );
          }
          return Center(child: Text(tr("Failed to load district")));
        },
      ),
    ),
    );
  }

  void _onToggle(String id){
    setState(() {openId = openId == id ? null : id;});
  }

  void _onNewEmergency(){
    Navigator.push(context, MaterialPageRoute(builder: (_) => const PickEmergencyPage()));
  }

  // a referral not sent yet opens on its proposal, so it can still be sent or cancelled
  void _openCase(String caseId){
    ReferralStates st = BlocProvider.of<ReferralBloc>(context).state;
    bool notSent = st is LoadedReferralState && st.byId(caseId)?.status == CaseStatus.proposed;
    Navigator.push(context, MaterialPageRoute(builder: (_) => notSent ? ProposalPage(caseId: caseId) : CaseStatusPage(caseId: caseId)));
  }
}

String _greeting(){
  int h = DateTime.now().hour;
  if(h < 12){return "Good morning";}
  if(h < 17){return "Good afternoon";}
  return "Good evening";
}

Widget _header(double width,BuildContext context,DistrictData d){
  return Padding(
    padding: EdgeInsets.fromLTRB(width*0.05, 12, width*0.05, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SvgPicture.asset("assets/svg/logo.svg",height: 32,),
            const Spacer(),
            const LangSwitch(),
            const SizedBox(width: 8,),
            const SignOutButton(),
          ],
        ),
        const SizedBox(height: 22,),
        Text(tr(_greeting()),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 15)),),
        Text(trf("Sister {0}", [d.phc.nurse]),style: TextStyle(fontFamily: Fonts.outfit,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 30),height: 1.15),),
        const SizedBox(height: 4,),
        Text("${d.phc.name} · ${tr("night shift")}",style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 14)),),
      ],
    ),
  );
}

Widget _sectionLabel(BuildContext context,String title,String trailing){
  return Row(
    children: [
      Expanded(child: Text(tr(title),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12),letterSpacing: 1.1),)),
      Text(tr(trailing),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
    ],
  );
}

Widget _emptyCases(BuildContext context){
  return Container(
    padding: const EdgeInsets.all(16),
    color: Colors.white,
    child: Row(
      children: [
        SvgPicture.asset("assets/svg/ws_ambulance.svg",height: 40,),
        const SizedBox(width: 12,),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr("No mothers on the way"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
              Text(tr("Referrals you send tonight show up here."),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
            ],
          ),
        ),
      ],
    ),
  );
}

// one white card per referral: who, what, where to, and how it stands
Widget _caseTile(double height,BuildContext context,ReferralCase c,DistrictData d,DateTime now,VoidCallback onTap){
  String target = c.confirmedId ?? c.primaryId ?? c.proposal?.proposed?.facility.id ?? "";
  Facility? f = target.isNotEmpty ? d.facility(target) : null;
  int eta = f != null ? RoutingEngine.eta(f.km) : 0;
  double progress = 0;
  if(f != null && c.sentAt != null){progress = now.difference(c.sentAt!).inSeconds / (eta * 60);}
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        color: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text("${c.patient.name} · ${c.patient.bloodGroup ?? "?"}",maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.outfit,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 19)),)),
                const SizedBox(width: 8,),
                if(f != null) Text(trf("{0} min", [eta]),style: TextStyle(fontFamily: Fonts.outfit,color: const Color(0xFF2E3790),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 18)),),
              ],
            ),
            const SizedBox(height: 4,),
            Text(tr(c.emergency.label),maxLines: 2,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 14)),),
            if(f != null && c.sentAt != null) const SizedBox(height: 14,),
            if(f != null && c.sentAt != null) RouteProgress(progress: progress.clamp(0.04, 0.96),from: d.phc.name,to: f.name,),
            const SizedBox(height: 14,),
            Row(
              children: [
                c.isWaiting && c.deadline != null ? _waitingChip(context, c.deadline!.difference(now).inSeconds) : StatusPill(status: c.status),
                const SizedBox(width: 10,),
                Expanded(child: Text(f != null && c.sentAt == null ? tr(f.name) : "",maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),)),
                Text(c.id,style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF9096AD),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
              ],
            ),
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
    color: const Color(0xFFFEF3C7),
    child: Text(trf("Waiting {0}", ["${left ~/ 60}:${(left % 60).toString().padLeft(2, "0")}"]),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFFB45309),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
  );
}

// name with distance under it, status on the right; tap opens the check-in summary
Widget _hospitalRow(BuildContext context,Facility f,Checkin? c,DateTime? fullAt,DateTime now,bool testSetting,bool open,bool divider,VoidCallback onTap){
  bool fresh = c != null && now.difference(c.time) < RoutingEngine.shiftLength;
  bool isFull = fullAt != null && now.difference(fullAt) < RoutingEngine.fullLength;
  bool ok = fresh && !isFull;
  int yes = c == null ? 0 : c.items.values.where((v) => v == true).length;
  int total = c == null ? 0 : c.items.length;
  String label = isFull ? "Full" : (!fresh ? "No check-in" : (testSetting ? "Always ready (test setting)" : "Checked in"));
  Color fg = ok ? const Color(0xFF15803D) : const Color(0xFFB45309);
  return Column(
    children: [
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16,vertical: 14),
          child: Row(
            children: [
              Container(height: 10,width: 10,color: fg,),
              const SizedBox(width: 14,),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr(f.name),maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 16)),),
                    Text(trf("{0} km", [f.km.toStringAsFixed(0)]),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
                  ],
                ),
              ),
              Text(tr(label),style: TextStyle(fontFamily: Fonts.nunito,color: fg,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 14)),),
              const SizedBox(width: 6,),
              Icon(open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,color: const Color(0xFF9096AD),size: Responsive.icon(context, 20),),
            ],
          ),
        ),
      ),
      if(open) Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(40, 0, 16, 14),
        padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 10),
        color: const Color(0xFFF6F7FB),
        child: Text(testSetting ? tr("Test setting on the server: this hospital counts as checked in with everything. It is not a real check-in.") : c == null ? tr("No check-in yet tonight") : trf("{0} of {1} checks ready · checked in {2}", [yes, total, DateFormat("HH:mm").format(c.time)]),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
      ),
      if(divider) Container(height: 1,margin: const EdgeInsets.only(left: 40),color: const Color(0xFFEDEFF5)),
    ],
  );
}