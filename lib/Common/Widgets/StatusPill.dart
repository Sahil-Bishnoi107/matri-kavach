import 'package:flutter/material.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';

class StatusPill extends StatelessWidget {
  final String status;
  const StatusPill({super.key,required this.status});

  @override
  Widget build(BuildContext context) {
    Color fg = const Color(0xFF6B7080);
    Color bg = const Color(0xFFF6F7FB);
    String label = status[0] + status.substring(1).toLowerCase().replaceAll("_", " ");
    if(status == "READY" || status == "CONFIRMED" || status == "TEAM_READY" || status == "CLOSED" || status == "DISCHARGED"){fg = const Color(0xFF15803D);bg = const Color(0xFFDCFCE7);}
    else if(status == "NOT_READY" || status == "FULL" || status == "ESCALATED" || status == "NOT_ARRIVED"){fg = const Color(0xFFC73E3E);bg = const Color(0xFFFFE9E9);}
    if(status == "SENT"){label = "Waiting";}
    if(status == "NOT_READY"){label = "Not ready";}
    if(status == "TEAM_READY"){label = "Team ready";}
    if(status == "UNCERTAIN"){label = "No check-in";}
    if(status == "CANCELLED"){fg = const Color(0xFF6B7080);bg = const Color(0xFFF6F7FB);}
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8,vertical: 4),
      decoration: BoxDecoration(color: bg,borderRadius: BorderRadius.zero),
      child: Text(tr(label),style: TextStyle(fontFamily: Fonts.urbanist,color: fg,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
    );
  }
}
