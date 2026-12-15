import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:matri_kavach/Common/Widgets/PaintedBackground.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/District/Domain/Facility.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Driver/Presentation/Pages/DriverPage.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/LabourRoom/Presentation/Pages/LabourHomePage.dart';
import 'package:matri_kavach/Nurse/Presentation/Pages/NurseHomePage.dart';
import 'package:matri_kavach/Referral/Domain/Checklists.dart';
import 'package:matri_kavach/Referral/Domain/ReferralCase.dart';
import 'package:matri_kavach/Referral/Domain/RoutingEngine.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralBloc.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralStates.dart';

class RolePickerPage extends StatefulWidget {
  const RolePickerPage({super.key});

  @override
  State<RolePickerPage> createState() => _RolePickerPageState();
}

class _RolePickerPageState extends State<RolePickerPage> {
  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: BlocBuilder<DistrictBloc, DistrictStates>(
        builder: (context, state) {
          if (state is LoadingDistrictState || state is InitialDistrictState) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF15803D)));
          } else if (state is LoadedDistrictState) {
            DistrictData d = state.district;
            return Stack(
              children: [
                const Positioned.fill(child: PaintedBackground(kind: "route",bandHeight: 330,)),
                SafeArea(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: width*0.04),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: height*0.03,),
                        _header(width, context, d.name),
                        SizedBox(height: height*0.075,),
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Text("Choose your workspace",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
                        ),
                        SizedBox(height: height*0.012,),
                        Container(
                          decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
                          child: Column(
                            children: [
                              _workspaceRow(context, "assets/svg/ws_phc.svg", d.phc.name, "Refer a mother · Sister ${d.phc.nurse}", _onNurse, false),
                              _workspaceRow(context, "assets/svg/ws_labour.svg", "Labour room", "Shift check-in and incoming mothers", () => _onLabour(d), false),
                              _workspaceRow(context, "assets/svg/ws_ambulance.svg", "108 Ambulance", "Route to the confirmed hospital", _onDriver, true),
                            ],
                          ),
                        ),
                        SizedBox(height: height*0.014,),
                        BlocBuilder<ReferralBloc, ReferralStates>(
                          builder: (context, rState) {
                            List<ReferralCase> cases = rState is LoadedReferralState ? rState.cases : [];
                            int hospitals = d.facilities.where((f) => f.isHospital).length;
                            int ready = RoutingEngine.readyCount(d.facilities, d.checkins, d.fullAt, DateTime.now());
                            return Row(
                              children: [
                                _statBox(context, "Hospitals ready", "$ready", " of $hospitals", const Color(0xFF15803D)),
                                SizedBox(width: width*0.025,),
                                _statBox(context, "Active referrals", "${cases.where((c) => c.isOpen).length}", "", const Color(0xFF1D2939)),
                              ],
                            );
                          },
                        ),
                        SizedBox(height: height*0.05,),
                        Center(child: Text(Checklists.signedBy,textAlign: TextAlign.center,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 12)),)),
                        SizedBox(height: height*0.03,),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }
          return const Center(child: Text("Failed to load district"));
        },
      ),
    );
  }

  void _onNurse(){
    Navigator.push(context, MaterialPageRoute(builder: (_) => const NurseHomePage()));
  }

  void _onDriver(){
    Navigator.push(context, MaterialPageRoute(builder: (_) => const DriverPage()));
  }

  void _onLabour(DistrictData district){
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(height: 4,width: 40,decoration: BoxDecoration(color: const Color(0xFFD0D5DD),borderRadius: BorderRadius.circular(4)),)),
                const SizedBox(height: 16,),
                Text("Select your hospital",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 19)),),
                const SizedBox(height: 12,),
                for(Facility f in district.facilities) _facilityRow(context, f, () => _openLabour(ctx, f.id)),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openLabour(BuildContext sheetContext,String facilityId){
    Navigator.pop(sheetContext);
    Navigator.push(context, MaterialPageRoute(builder: (_) => LabourHomePage(facilityId: facilityId)));
  }
}

Widget _header(double width,BuildContext context,String district){
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SvgPicture.asset("assets/svg/logo.svg",height: 40,),
            const SizedBox(width: 10,),
            Text("Matri-Kavach",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF15803D),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
          ],
        ),
        const SizedBox(height: 14,),
        SizedBox(width: width*0.68,child: Text("Every mother to a hospital ready for her",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 28),height: 1.15),)),
        const SizedBox(height: 10,),
        Text("$district district · night shift",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF475467),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 14)),),
      ],
    ),
  );
}

Widget _workspaceRow(BuildContext context,String svg,String title,String subtitle,VoidCallback onTap,bool isLast){
  return InkWell(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFF2F4F7)))),
      child: Row(
        children: [
          SvgPicture.asset(svg,height: 52,),
          const SizedBox(width: 14,),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 16)),),
                const SizedBox(height: 2,),
                Text(subtitle,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
              ],
            ),
          ),
          SvgPicture.asset("assets/svg/ic_chevron.svg",height: 18,),
        ],
      ),
    ),
  );
}

Widget _statBox(BuildContext context,String label,String value,String suffix,Color color){
  return Expanded(
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),),
          const SizedBox(height: 4,),
          Text.rich(TextSpan(children: [
            TextSpan(text: value,style: TextStyle(fontFamily: Fonts.urbanist,color: color,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 22)),),
            TextSpan(text: suffix,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF98A2B3),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 14)),),
          ])),
        ],
      ),
    ),
  );
}

Widget _facilityRow(BuildContext context,Facility f,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 12),
      decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10),border: Border.all(color: const Color(0xFFE4E7EC))),
      child: Row(
        children: [
          SvgPicture.asset("assets/svg/ws_labour.svg",height: 44,),
          const SizedBox(width: 12,),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(f.name,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1D2939),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 16)),),
                Text(f.isHospital ? "${f.inCharge} · ${f.km.toStringAsFixed(0)} km" : "Medical college · ${f.km.toStringAsFixed(0)} km",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF667085),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
              ],
            ),
          ),
          SvgPicture.asset("assets/svg/ic_chevron.svg",height: 18,),
        ],
      ),
    ),
  );
}
