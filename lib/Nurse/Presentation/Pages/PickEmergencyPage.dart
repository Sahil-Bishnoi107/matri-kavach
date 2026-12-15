import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:matri_kavach/Common/Widgets/PageFrame.dart';
import 'package:matri_kavach/Common/Widgets/PaintedBackground.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Nurse/Presentation/Pages/PatientFormPage.dart';
import 'package:matri_kavach/Referral/Domain/Checklists.dart';

class PickEmergencyPage extends StatefulWidget {
  const PickEmergencyPage({super.key});

  @override
  State<PickEmergencyPage> createState() => _PickEmergencyPageState();
}

class _PickEmergencyPageState extends State<PickEmergencyPage> {
  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    List<Emergency> mother = Checklists.emergencies.where((e) => e.routed && e.id != "newborn").toList();
    List<Emergency> baby = Checklists.emergencies.where((e) => e.routed && e.id == "newborn").toList();
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: PageFrame(
        title: "What is happening\nto her?",
        subtitle: "Tap one. No diagnosis needed.",
        largeTitle: true,
        background: const PaintedBackground(kind: "wave",),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: width*0.04),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: height*0.035,),
              _groupLabel(context, "MOTHER"),
              const SizedBox(height: 8,),
              _emergencyList(context, mother, _onPick),
              SizedBox(height: height*0.018,),
              _groupLabel(context, "NEWBORN"),
              const SizedBox(height: 8,),
              _emergencyList(context, baby, _onPick),
              SizedBox(height: height*0.018,),
              _otherRow(context, _onOther),
              SizedBox(height: height*0.02,),
              Center(child: Text(Checklists.signedBy,textAlign: TextAlign.center,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 11)),)),
              SizedBox(height: height*0.03,),
            ],
          ),
        ),
      ),
    );
  }

  void _onPick(Emergency e){
    Navigator.push(context, MaterialPageRoute(builder: (_) => PatientFormPage(emergency: e)));
  }

  void _onOther(){
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        icon: SvgPicture.asset("assets/svg/em_other.svg",height: 44,),
        title: Text("Call the doctor now",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 18)),),
        content: Text("Other emergencies are never routed by the app. Speak to the doctor on call first.",textAlign: TextAlign.center,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
        actions: [
          InkWell(
            onTap: () => Navigator.pop(ctx),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 8),
              child: Text("OK",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF15803D),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 14)),),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _groupLabel(BuildContext context,String text){
  return Text(text,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12),letterSpacing: 0.6),);
}

Widget _emergencyList(BuildContext context,List<Emergency> list,void Function(Emergency) onPick){
  return Container(
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
    child: Column(
      children: [
        for(int i = 0; i < list.length; i++) _emergencyRow(context, list[i], i == list.length - 1, () => onPick(list[i])),
      ],
    ),
  );
}

Widget _emergencyRow(BuildContext context,Emergency e,bool isLast,VoidCallback onTap){
  String needs = e.requires.take(2).map((id) => Checklists.item(id).short).join(", ");
  return InkWell(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 11),
      decoration: BoxDecoration(border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFF2F4F7)))),
      child: Row(
        children: [
          SvgPicture.asset(e.svg,height: 50,),
          const SizedBox(width: 12,),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.label,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
                const SizedBox(height: 1,),
                Text(e.hindi,maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 12)),),
                Text("Needs $needs",maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF98A2B3),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),),
              ],
            ),
          ),
          SvgPicture.asset("assets/svg/ic_chevron.svg",height: 18,),
        ],
      ),
    ),
  );
}

Widget _otherRow(BuildContext context,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: CustomPaint(
      painter: _DashedBorder(),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.7),borderRadius: BorderRadius.circular(10)),
        child: Row(
          children: [
            SvgPicture.asset("assets/svg/em_other.svg",height: 36,),
            const SizedBox(width: 12,),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Something else",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 14)),),
                  Text("Call the doctor on duty first",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 12)),),
                ],
              ),
            ),
            Text("Call",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFB45309),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
          ],
        ),
      ),
    ),
  );
}

class _DashedBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    Paint p = Paint()..color = const Color(0xFFD0D5DD)..style = PaintingStyle.stroke..strokeWidth = 1.5;
    Path border = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)));
    for(var m in border.computeMetrics()){
      double d = 0;
      while(d < m.length){
        canvas.drawPath(m.extractPath(d, d + 5), p);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
