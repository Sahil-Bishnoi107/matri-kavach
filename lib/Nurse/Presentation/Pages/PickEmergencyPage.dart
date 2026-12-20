import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Common/Widgets/PageFrame.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Nurse/Presentation/Pages/PatientFormPage.dart';
import 'package:matri_kavach/Referral/Domain/Checklists.dart';

class PickEmergencyPage extends StatefulWidget {
  const PickEmergencyPage({super.key});

  @override
  State<PickEmergencyPage> createState() => _PickEmergencyPageState();
}

class _PickEmergencyPageState extends State<PickEmergencyPage> {
  Emergency? picked;
  bool other = false;

  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    List<Emergency> list = Checklists.emergencies.where((e) => e.routed).toList();
    String needs = picked == null ? "" : trf("Needs {0}", [picked!.requires.take(2).map((id) => tr(Checklists.item(id).short)).join(tr(" and "))]);
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: PageFrame(
        title: "What is happening to her?",
        subtitle: "Tap one. No diagnosis needed.",
        largeTitle: true,
        bottom: _bottomBar(context, needs),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: width*0.05),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: height*0.033,),
              _grid(width, context, list),
              SizedBox(height: height*0.016,),
              _otherRow(context, other, _onOther),
              SizedBox(height: height*0.02,),
              Center(child: Text(tr(Checklists.signedBy),textAlign: TextAlign.center,style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 11)),)),
              SizedBox(height: height*0.02,),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomBar(BuildContext context,String needs){
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if(picked != null || other) Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(other ? tr("We will not route this one") : needs,textAlign: TextAlign.center,style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
        ),
        BigButton(label: other ? "Call the doctor on duty" : "Continue",color: const Color(0xFFC73E3E),trailingSvg: other ? null : "assets/svg/ic_arrow_white.svg",onTap: (picked == null && !other) ? null : (other ? _onCallDoctor : _onContinue),),
      ],
    );
  }

  void _onPickTile(Emergency e){
    setState(() {picked = e;other = false;});
  }

  void _onOther(){
    setState(() {other = !other;picked = null;});
  }

  void _onContinue(){
    Navigator.push(context, MaterialPageRoute(builder: (_) => PatientFormPage(emergency: picked!)));
  }

  void _onCallDoctor(){
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        icon: SvgPicture.asset("assets/svg/em_other.svg",height: 44,),
        title: Text(tr("Call the doctor now"),style: TextStyle(fontFamily: Fonts.outfit,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 18)),),
        content: Text(tr("Other emergencies are never routed by the app. Speak to the doctor on call first."),textAlign: TextAlign.center,style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
        actions: [
          InkWell(
            onTap: () => Navigator.pop(ctx),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 8),
              child: Text(tr("OK"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 14)),),
            ),
          ),
        ],
      ),
    );
  }

  Widget _grid(double width,BuildContext context,List<Emergency> list){
    double tile = (width*0.9 - 12) / 2;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for(Emergency e in list) _tile(context, e, tile, picked?.id == e.id, () => _onPickTile(e)),
      ],
    );
  }
}

Widget _tile(BuildContext context,Emergency e,double size,bool selected,VoidCallback onTap){
  Color text = selected ? Colors.white : const Color(0xFF1B1F4B);
  Color sub = selected ? const Color(0xFFC9D0F5) : const Color(0xFF6B7080);
  return InkWell(
    onTap: onTap,
    child: Container(
      // grows with the text instead of a fixed height, so large font settings don't overflow
      width: size,
      constraints: const BoxConstraints(minHeight: 128),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: selected ? const Color(0xFF2E3790) : Colors.white,border: Border.all(color: selected ? const Color(0xFF2E3790) : const Color(0xFFD9DCEA))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 40,width: 40,
            decoration: BoxDecoration(color: selected ? const Color(0xFFFF6B6B) : const Color(0xFF2E3790),shape: BoxShape.circle),
            child: Center(child: SvgPicture.asset(e.svg,height: 40,)),
          ),
          const SizedBox(height: 12,),
          Text(tr(e.label),maxLines: 2,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.nunito,color: text,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 16),height: 1.15),),
          const SizedBox(height: 2,),
          Text(tr(e.hindi),maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(color: sub,fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 12)),),
        ],
      ),
    ),
  );
}

Widget _otherRow(BuildContext context,bool selected,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    child: Container(
      height: 52,width: double.infinity,
      decoration: BoxDecoration(color: selected ? const Color(0xFFECEFFD) : const Color(0xFFF6F7FB),border: Border.all(color: selected ? const Color(0xFF2E3790) : const Color(0xFFF6F7FB),width: 1.5)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset("assets/svg/ic_phone.svg",height: 18,colorFilter: ColorFilter.mode(selected ? const Color(0xFF2E3790) : const Color(0xFF4A5090), BlendMode.srcIn),),
          const SizedBox(width: 10,),
          Flexible(child: Text("${tr("Something else?")} ${tr("Call the doctor first")}",maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontFamily: Fonts.nunito,color: selected ? const Color(0xFF2E3790) : const Color(0xFF4A5090),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),)),
        ],
      ),
    ),
  );
}
