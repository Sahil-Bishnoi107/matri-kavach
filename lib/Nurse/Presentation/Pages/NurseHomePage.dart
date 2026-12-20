import 'package:flutter/material.dart';
import 'package:matri_kavach/Helpers/ServerClock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/Auth/Presentation/Widgets/SignOutButton.dart';
import 'package:intl/intl.dart';
import 'package:matri_kavach/Call/Presentation/Widgets/CallButton.dart';
import 'package:matri_kavach/Call/Presentation/Widgets/CallScope.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/District/Domain/Checkin.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/District/Domain/Facility.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Helpers/AppText.dart';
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
                      _header(context, d, open, RoutingEngine.readyCount(d.facilities, d.checkins, d.fullAt, now), hospitals.length),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _sectionLabel(context, "On the way", cases.isEmpty ? "" : trf("{0} open", [open])),
                              if(cases.isEmpty) _emptyCases(context),
                              for(ReferralCase c in cases.reversed) _caseTile(context, c, d, now, () => _openCase(c.id)),
                              const SizedBox(height: 12,),
                              _sectionLabel(context, "Hospitals tonight", ""),
                              Container(
                                color: Colors.white,
                                child: Column(
                                  children: [
                                    for(int i = 0; i < hospitals.length; i++) _hospitalRow(context, hospitals[i], d.checkins[hospitals[i].id], d.fullAt[hospitals[i].id], now, d.alwaysReady == hospitals[i].id, openId == hospitals[i].id, i > 0, () => _onToggle(hospitals[i].id)),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20,),
                              const CallButton(party: "nurse",),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        color: Colors.white,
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

Widget _header(BuildContext context,DistrictData d,int open,int checkedIn,int hospitals){
  return Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            SignOutButton(),
            Spacer(),
            LangSwitch(),
          ],
        ),
        const SizedBox(height: 12,),
        Text(tr(_greeting()),style: AppText.small(context),),
        Text(trf("Sister {0}", [d.phc.nurse]),style: AppText.heading(context),),
        Text("${d.phc.name} · ${tr("night shift")}",style: AppText.small(context),),
        const SizedBox(height: 14,),
        Row(
          children: [
            Expanded(child: _summaryTile(context, "$open", open == 1 ? "mother on the way" : "mothers on the way", true)),
            const SizedBox(width: 8,),
            Expanded(child: _summaryTile(context, trf("{0} of {1}", [checkedIn, hospitals]), "hospitals checked in", false)),
          ],
        ),
      ],
    ),
  );
}

Widget _summaryTile(BuildContext context,String value,String label,bool lead){
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 10),
    color: lead ? const Color(0xFFECEFFD) : const Color(0xFFF6F7FB),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value,style: AppText.title(context, color: lead ? const Color(0xFF2E3790) : const Color(0xFF1B1F4B),weight: FontWeight.w700),),
        Text(tr(label),maxLines: 1,overflow: TextOverflow.ellipsis,style: AppText.small(context, color: lead ? const Color(0xFF4A5090) : const Color(0xFF6B7080)),),
      ],
    ),
  );
}

Widget _sectionLabel(BuildContext context,String title,String trailing){
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Expanded(child: Text(tr(title),style: AppText.small(context, weight: FontWeight.w700),)),
        Text(trailing,style: AppText.small(context, color: const Color(0xFF2E3790),weight: FontWeight.w700),),
      ],
    ),
  );
}

Widget _emptyCases(BuildContext context){
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    color: Colors.white,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr("No mothers on the way"),style: AppText.body(context, weight: FontWeight.w700),),
        Text(tr("Referrals you send tonight show up here."),style: AppText.small(context, weight: FontWeight.w500),),
      ],
    ),
  );
}

// one white card per referral: who, what, where to, and how it stands; tap opens the case
Widget _caseTile(BuildContext context,ReferralCase c,DistrictData d,DateTime now,VoidCallback onTap){
  String target = c.confirmedId ?? c.primaryId ?? c.proposal?.proposed?.facility.id ?? "";
  Facility? f = target.isNotEmpty ? d.facility(target) : null;
  int eta = f != null ? RoutingEngine.eta(f.km) : 0;
  double progress = 0;
  if(f != null && c.sentAt != null){progress = now.difference(c.sentAt!).inSeconds / (eta * 60);}
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        color: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text("${c.patient.name} · ${c.patient.bloodGroup ?? "?"}",maxLines: 1,overflow: TextOverflow.ellipsis,style: AppText.title(context),)),
                const SizedBox(width: 8,),
                if(f != null) Text(trf("{0} min", [eta]),style: AppText.title(context, color: const Color(0xFF2E3790)),),
              ],
            ),
            const SizedBox(height: 2,),
            Text(tr(c.emergency.label),maxLines: 2,overflow: TextOverflow.ellipsis,style: AppText.body(context, color: const Color(0xFF6B7080)),),
            if(f != null) const SizedBox(height: 12,),
            if(f != null) _routeLine(context, c.sentAt == null ? 0 : progress.clamp(0.0, 1.0), d.phc.name, f.name),
            const SizedBox(height: 10,),
            Row(
              children: [
                Expanded(child: Text(_statusText(c, d, now),maxLines: 1,overflow: TextOverflow.ellipsis,style: AppText.small(context, color: _statusColor(c),weight: FontWeight.w700),)),
                const SizedBox(width: 8,),
                Text(c.id,style: AppText.small(context, color: const Color(0xFF9096AD),weight: FontWeight.w700),),
                const SizedBox(width: 4,),
                Icon(Icons.chevron_right_rounded,color: const Color(0xFF9096AD),size: Responsive.icon(context, 16),),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _routeLine(BuildContext context,double progress,String from,String to){
  return Column(
    children: [
      LayoutBuilder(
        builder: (context, box) {
          return Container(
            height: 4,
            color: const Color(0xFFE3E6F0),
            alignment: Alignment.centerLeft,
            child: Container(height: 4,width: box.maxWidth * progress,color: const Color(0xFF2E3790),),
          );
        },
      ),
      const SizedBox(height: 6,),
      Row(
        children: [
          Expanded(child: Text(tr(from),maxLines: 1,overflow: TextOverflow.ellipsis,style: AppText.small(context),)),
          Text(tr(to),style: AppText.small(context),),
        ],
      ),
    ],
  );
}

// the case's state in plain words, as the nurse needs it
String _statusText(ReferralCase c,DistrictData d,DateTime now){
  if(c.status == CaseStatus.proposed){return tr("Not sent yet · tap to send or cancel");}
  if(c.isWaiting && c.stage == "choose"){return tr("Both said yes · choose the hospital");}
  if(c.isWaiting && c.deadline != null){
    int left = c.deadline!.difference(now).inSeconds;
    if(left < 0){left = 0;}
    String mmss = "${left ~/ 60}:${(left % 60).toString().padLeft(2, "0")}";
    return c.stage == "call" ? trf("No reply yet · one more minute · {0}", [mmss]) : trf("Waiting for the hospital's yes · {0}", [mmss]);
  }
  if(c.isWaiting){return tr("No hospital said yes · call the district");}
  if(c.status == CaseStatus.teamReady){return tr("Team ready at the door");}
  if(c.status == CaseStatus.confirmed && c.confirmedId != null){return trf("{0} said yes", [d.facility(c.confirmedId!).name]);}
  return tr(c.status[0] + c.status.substring(1).toLowerCase().replaceAll("_", " "));
}

Color _statusColor(ReferralCase c){
  if(c.status == CaseStatus.confirmed || c.status == CaseStatus.teamReady){return const Color(0xFF15803D);}
  if(c.isWaiting && c.stage == "choose"){return const Color(0xFF2E3790);}
  if(c.isWaiting && (c.deadline == null || c.stage == "call")){return const Color(0xFFC73E3E);}
  if(c.isWaiting){return const Color(0xFFB45309);}
  return const Color(0xFF6B7080);
}

// name with distance and drive time under it, status on the right; tap opens the check-in summary
Widget _hospitalRow(BuildContext context,Facility f,Checkin? c,DateTime? fullAt,DateTime now,bool testSetting,bool open,bool divider,VoidCallback onTap){
  bool fresh = c != null && now.difference(c.time) < RoutingEngine.shiftLength;
  bool isFull = fullAt != null && now.difference(fullAt) < RoutingEngine.fullLength;
  int yes = c == null ? 0 : c.items.values.where((v) => v == true).length;
  int total = c == null ? 0 : c.items.length;
  String label = isFull ? "Full" : (!fresh ? "No check-in" : (testSetting ? "Always ready (test setting)" : "Checked in"));
  Color fg = isFull ? const Color(0xFFC73E3E) : (fresh ? const Color(0xFF15803D) : const Color(0xFFB45309));
  return Column(
    children: [
      if(divider) Container(height: 1,color: const Color(0xFFEDEFF5)),
      InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14,vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr(f.name),maxLines: 1,overflow: TextOverflow.ellipsis,style: AppText.body(context, weight: FontWeight.w700),),
                    Text(trf("{0} km · about {1} min", [f.km.toStringAsFixed(0), RoutingEngine.eta(f.km)]),style: AppText.small(context),),
                  ],
                ),
              ),
              const SizedBox(width: 8,),
              Text(tr(label),style: AppText.small(context, color: fg,weight: FontWeight.w700),),
              const SizedBox(width: 4,),
              Icon(open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,color: const Color(0xFF9096AD),size: Responsive.icon(context, 18),),
            ],
          ),
        ),
      ),
      if(open) Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 10),
        color: const Color(0xFFF6F7FB),
        child: Text(testSetting ? tr("Test setting on the server: this hospital counts as checked in with everything. It is not a real check-in.") : c == null ? tr("No check-in yet tonight") : trf("{0} of {1} checks ready · checked in {2} by {3}", [yes, total, DateFormat("HH:mm").format(c.time), c.by]),style: AppText.small(context, color: const Color(0xFF4A5090)),),
      ),
    ],
  );
}