import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Common/Widgets/PageBand.dart';
import 'package:matri_kavach/Common/Widgets/PageFrame.dart';
import 'package:matri_kavach/District/Domain/Patient.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Nurse/Presentation/Pages/ProposalPage.dart';
import 'package:matri_kavach/Referral/Domain/Checklists.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralBloc.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralEvents.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralStates.dart';

class PatientFormPage extends StatefulWidget {
  final Emergency emergency;
  const PatientFormPage({super.key,required this.emergency});

  @override
  State<PatientFormPage> createState() => _PatientFormPageState();
}

class _PatientFormPageState extends State<PatientFormPage> {
  TextEditingController nameController = TextEditingController();
  TextEditingController ageController = TextEditingController();
  TextEditingController phoneController = TextEditingController();
  String? bloodGroup;
  bool? familyTold;
  bool submitted = false;
  String? prevCaseId;

  @override
  void initState() {
    super.initState();
    DistrictStates st = BlocProvider.of<DistrictBloc>(context).state;
    if(st is LoadedDistrictState){
      Patient m = st.district.mother;
      nameController.text = m.name;
      ageController.text = m.age?.toString() ?? "";
      phoneController.text = m.familyPhone;
      bloodGroup = m.bloodGroup;
    }
    ReferralStates rs = BlocProvider.of<ReferralBloc>(context).state;
    if(rs is LoadedReferralState){prevCaseId = rs.lastCreatedId;}
  }

  @override
  void dispose() {
    nameController.dispose();
    ageController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: BlocListener<ReferralBloc, ReferralStates>(
        listener: _onReferralState,
        child: PageFrame(
          title: "Mother's details",
          subtitle: "Only blood group changes the route",
          color: const Color(0xFFF6F7FB),
          background: PageBand(bandHeight: height*0.178,shapesHeight: height*0.142,),
          bottom: BigButton(label: submitted ? "Finding ready hospital..." : "Find ready hospital",color: const Color(0xFFC73E3E),svg: submitted ? null : "assets/svg/ic_arrow_white.svg",onTap: submitted ? null : _onSubmit,),
          child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: width*0.04),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: height*0.045,),
                      _emergencyBanner(context, widget.emergency),
                      if(widget.emergency.safetyNote != null) SizedBox(height: height*0.012,),
                      if(widget.emergency.safetyNote != null) _safetyNote(context, widget.emergency.safetyNote!),
                      SizedBox(height: height*0.022,),
                      _label(context, "Name"),
                      _field(context, nameController, TextInputType.name),
                      SizedBox(height: height*0.015,),
                      Row(
                        children: [
                          Expanded(flex: 2,child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [_label(context, "Age"), _field(context, ageController, TextInputType.number)],)),
                          SizedBox(width: width*0.03,),
                          Expanded(flex: 3,child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [_label(context, "Family phone"), _field(context, phoneController, TextInputType.phone)],)),
                        ],
                      ),
                      SizedBox(height: height*0.015,),
                      _label(context, "Blood group"),
                      Wrap(
                        spacing: 8,runSpacing: 8,
                        children: [
                          for(String g in [...Checklists.bloodGroups, "Unknown"]) _chip(context, g, (bloodGroup ?? "Unknown") == g, () => _onBloodGroup(g)),
                        ],
                      ),
                      SizedBox(height: height*0.018,),
                      _label(context, "Family told details go to the hospital?"),
                      Row(
                        children: [
                          _chip(context, "Yes", familyTold == true, () => _onFamilyTold(true)),
                          const SizedBox(width: 8,),
                          _chip(context, "No", familyTold == false, () => _onFamilyTold(false)),
                          const SizedBox(width: 8,),
                          _chip(context, "Unknown", familyTold == null, () => _onFamilyTold(null)),
                        ],
                      ),
                      SizedBox(height: height*0.03,),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  void _onBloodGroup(String g){
    setState(() { bloodGroup = g == "Unknown" ? null : g; });
  }

  void _onFamilyTold(bool? v){
    setState(() { familyTold = v; });
  }

  void _onSubmit(){
    setState(() { submitted = true; });
    Patient p = Patient(name: nameController.text.trim().isEmpty ? "Unknown" : nameController.text.trim(),age: int.tryParse(ageController.text.trim()),bloodGroup: bloodGroup,familyPhone: phoneController.text.trim(),familyTold: familyTold);
    BlocProvider.of<ReferralBloc>(context).add(CreateCaseEvent(emergencyId: widget.emergency.id,patient: p));
  }

  void _onReferralState(BuildContext context,ReferralStates state){
    if(!submitted || state is! LoadedReferralState){return;}
    if(state.lastCreatedId == null || state.lastCreatedId == prevCaseId){return;}
    String caseId = state.lastCreatedId!;
    prevCaseId = caseId;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ProposalPage(caseId: caseId)));
  }
}

Widget _emergencyBanner(BuildContext context,Emergency e){
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 10),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero,border: Border.all(color: const Color(0xFFE6E8F0))),
    child: Row(
      children: [
        SvgPicture.asset(e.svg,height: 40,),
        const SizedBox(width: 12,),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr("Emergency"),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),),
              Text(tr(e.label),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
              Text(trf("Needs: {0}", [e.requires.map((i) => tr(Checklists.item(i).short)).join(", ")]),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 11),height: 1.35),),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _safetyNote(BuildContext context,String note){
  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFFFFE9E9),borderRadius: BorderRadius.zero),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.warning_amber_rounded,color: const Color(0xFF2E3790),size: Responsive.icon(context, 18),),
        const SizedBox(width: 8,),
        Expanded(child: Text(tr(note),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFC73E3E),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),)),
      ],
    ),
  );
}

Widget _label(BuildContext context,String text){
  return Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(tr(text),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
  );
}

Widget _field(BuildContext context,TextEditingController controller,TextInputType type){
  return TextField(
    controller: controller,
    keyboardType: type,
    style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 15)),
    decoration: InputDecoration(
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14,vertical: 15),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.zero,borderSide: const BorderSide(color: Color(0xFFD9DCEA))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.zero,borderSide: const BorderSide(color: Color(0xFF2E3790),width: 1.5)),
    ),
  );
}

Widget _chip(BuildContext context,String label,bool selected,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.zero,
    child: Container(
      height: 42,
      constraints: const BoxConstraints(minWidth: 52),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? const Color(0xFF2E3790) : Colors.white,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: selected ? const Color(0xFF2E3790) : const Color(0xFFD9DCEA)),
      ),
      child: Text(tr(label),style: TextStyle(fontFamily: Fonts.urbanist,color: selected ? Colors.white : const Color(0xFF4A5090),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 14)),),
    ),
  );
}
