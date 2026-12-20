import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Common/Widgets/PageFrame.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Referral/Domain/CaseEvent.dart';
import 'package:matri_kavach/Referral/Domain/ReferralCase.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralBloc.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralStates.dart';

class TimelinePage extends StatefulWidget {
  final String caseId;
  const TimelinePage({super.key,required this.caseId});

  @override
  State<TimelinePage> createState() => _TimelinePageState();
}

class _TimelinePageState extends State<TimelinePage> {
  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: BlocBuilder<ReferralBloc, ReferralStates>(
        builder: (context, state) {
          if (state is LoadedReferralState && state.byId(widget.caseId) != null) {
            ReferralCase c = state.byId(widget.caseId)!;
            return PageFrame(
              title: "Timeline",
              subtitle: "${c.id} · ${tr(c.emergency.label)}",
              bottom: BigButton(label: "Copy timeline",color: const Color(0xFF2E3790),outlined: true,icon: Icons.copy_rounded,onTap: () => _onExport(c),),
              child: ListView(
                padding: EdgeInsets.fromLTRB(width*0.04, height*0.022, width*0.04, height*0.02),
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 16, 14, 4),
                    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero),
                    child: Column(
                      children: [
                        for(int i = 0; i < c.events.length; i++) _eventRow(context, c.events[i], c.sentAt, i == c.events.length - 1),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
          return Center(child: Text(tr("Failed to load timeline")));
        },
      ),
    );
  }

  void _onExport(ReferralCase c){
    String text = "Matri-Kavach ${c.id} · ${c.emergency.label}\n";
    for(CaseEvent e in c.events){
      text += "${DateFormat("HH:mm:ss").format(e.time)}  ${e.actor}: ${e.text}\n";
    }
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr("Timeline copied"))));
  }
}

Widget _eventRow(BuildContext context,CaseEvent e,DateTime? sentAt,bool isLast){
  String since = "";
  if(sentAt != null && !e.time.isBefore(sentAt)){
    int s = e.time.difference(sentAt).inSeconds;
    since = "+${s ~/ 60}:${(s % 60).toString().padLeft(2, "0")}";
  }
  Color dot = const Color(0xFF2E3790);
  if(e.type == "CONFIRMED" || e.type == "CLOSED" || e.type == "READY_OK" || e.type == "TEAM_READY"){dot = const Color(0xFF2E3790);}
  if(e.type == "REROUTE" || e.type == "CALL" || e.type == "ESCALATED" || e.type == "DISTRICT" || e.type == "MISMATCH" || e.type == "TIMEOUT"){dot = const Color(0xFF2E3790);}
  return IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 52,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(DateFormat("HH:mm").format(e.time),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF333333),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
              if(since.isNotEmpty) Text(tr(since),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF777777),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 10)),),
            ],
          ),
        ),
        Column(
          children: [
            Container(margin: const EdgeInsets.only(top: 3),height: 12,width: 12,decoration: BoxDecoration(color: dot,shape: BoxShape.circle,border: Border.all(color: Colors.white,width: 2)),),
            if(!isLast) Expanded(child: Container(width: 2,color: const Color(0xFFD7D7D7),)),
          ],
        ),
        const SizedBox(width: 12,),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr(e.actor),style: TextStyle(fontFamily: Fonts.urbanist,color: dot,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 11)),),
                const SizedBox(height: 2,),
                Text(tr(e.text),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF333333),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13),height: 1.4),),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
