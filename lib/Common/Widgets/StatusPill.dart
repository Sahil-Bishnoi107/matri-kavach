import 'package:flutter/material.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';

class StatusPill extends StatelessWidget {
  final String status;
  const StatusPill({super.key,required this.status});

  @override
  Widget build(BuildContext context) {
    Color fg = const Color(0xFF475467);
    Color bg = const Color(0xFFF2F4F7);
    String label = status[0] + status.substring(1).toLowerCase().replaceAll("_", " ");
    if(status == "READY" || status == "CONFIRMED" || status == "TEAM_READY" || status == "CLOSED" || status == "DISCHARGED"){fg = const Color(0xFF15803D);bg = const Color(0xFFE8F5EC);}
    else if(status == "NOT_READY" || status == "FULL" || status == "ESCALATED" || status == "NOT_ARRIVED"){fg = const Color(0xFFB42318);bg = const Color(0xFFFEECEB);}
    if(status == "SENT"){label = "Waiting";}
    if(status == "NOT_READY"){label = "Not ready";}
    if(status == "TEAM_READY"){label = "Team ready";}
    if(status == "UNCERTAIN"){label = "No check-in";}
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8,vertical: 4),
      decoration: BoxDecoration(color: bg,borderRadius: BorderRadius.circular(6)),
      child: Text(label,style: TextStyle(fontFamily: Fonts.urbanist,color: fg,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
    );
  }
}
