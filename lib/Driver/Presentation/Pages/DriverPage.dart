import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/Auth/Presentation/Widgets/SignOutButton.dart';
import 'package:matri_kavach/Call/Presentation/Widgets/CallButton.dart';
import 'package:matri_kavach/Call/Presentation/Widgets/CallScope.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Common/Widgets/PageFrame.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/District/Domain/Facility.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Referral/Domain/ReferralCase.dart';
import 'package:matri_kavach/Referral/Domain/RoutingEngine.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralBloc.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralStates.dart';
import 'package:url_launcher/url_launcher.dart';

class DriverPage extends StatefulWidget {
  const DriverPage({super.key});

  @override
  State<DriverPage> createState() => _DriverPageState();
}

class _DriverPageState extends State<DriverPage> {
  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    DistrictStates dState = BlocProvider.of<DistrictBloc>(context).state;
    return CallScope(
      party: "driver",
      child: Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: BlocBuilder<ReferralBloc, ReferralStates>(
        builder: (context, state) {
          if (state is LoadedReferralState && dState is LoadedDistrictState) {
            DistrictData d = dState.district;
            List<ReferralCase> jobs = state.cases.where((c) => c.ambulanceId != null && c.isOpen && (c.confirmedId ?? c.primaryId) != null).toList();
            return PageFrame(
              onLogout: _onLogout,
              title: "108 Ambulance",
              subtitle: trf(jobs.length == 1 ? "{0} active job" : "{0} active jobs", [jobs.length]),
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: width*0.04),
                child: Column(
                  children: [
                    SizedBox(height: height*0.022,),
                    if(jobs.isEmpty) _noJob(height, context),
                    for(ReferralCase c in jobs) _jobCard(height, width, context, c, d, d.facility(c.confirmedId ?? c.primaryId!), _openMaps),
                    SizedBox(height: height*0.02,),
                    const CallButton(party: "driver",),
                    SizedBox(height: height*0.03,),
                  ],
                ),
              ),
            );
          }
          return const Center(child: CircularProgressIndicator(color: Color(0xFF2E3790)));
        },
      ),
    ),
    );
  }

  void _onLogout(){
    confirmSignOut(context);
  }

  Future<void> _openMaps(double fromLat,double fromLng,double toLat,double toLng)async{
    Uri uri = Uri.parse("https://www.google.com/maps/dir/?api=1&origin=$fromLat,$fromLng&destination=$toLat,$toLng&travelmode=driving");
    try{
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    catch(e){
      print("Exception occured while opening maps : $e");
    }
  }
}

Widget _noJob(double height,BuildContext context){
  return Padding(
    padding: EdgeInsets.only(top: height*0.1),
    child: Column(
      children: [
        CircleAvatar(radius: 40,backgroundColor: const Color(0xFF2E3790).withValues(alpha: 0.12),child: Icon(Icons.airport_shuttle_rounded,color: const Color(0xFF2E3790),size: Responsive.icon(context, 38),),),
        SizedBox(height: height*0.02,),
        Text(tr("No job right now"),style: TextStyle(fontFamily: Fonts.outfit,color: const Color(0xFF333333),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 18)),),
        const SizedBox(height: 4,),
        Text(tr("A new pickup shows up here as soon as it is sent."),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF777777),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
      ],
    ),
  );
}

Widget _jobCard(double height,double width,BuildContext context,ReferralCase c,DistrictData d,Facility dest,Future<void> Function(double,double,double,double) onMaps){
  String amb = d.ambulances.firstWhere((a) => a.id == c.ambulanceId).name;
  return Container(
    margin: EdgeInsets.only(bottom: height*0.015),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if(c.rerouted) Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(color: Color(0xFF2E3790),borderRadius: BorderRadius.vertical(top: Radius.zero)),
          child: Row(
            children: [
              Icon(Icons.turn_right_rounded,color: Colors.white,size: Responsive.icon(context, 28),),
              const SizedBox(width: 10,),
              Expanded(child: Text(trf("TURN: new hospital {0}", [dest.name]),style: TextStyle(fontFamily: Fonts.nunito,color: Colors.white,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 17)),)),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.all(width*0.045),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("$amb · ${c.id}",style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF777777),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),),
              SizedBox(height: height*0.015,),
              _stop(context, Icons.trip_origin_rounded, const Color(0xFF2E3790), "Pick up", d.phc.name),
              Container(margin: const EdgeInsets.only(left: 11),height: 22,width: 2,color: const Color(0xFFD7D7D7),),
              _stop(context, Icons.location_on_rounded, const Color(0xFF2E3790), "Take her to", dest.name),
              SizedBox(height: height*0.015,),
              Text(trf(c.confirmedId != null ? "{0} km · about {1} min · hospital confirmed" : "{0} km · about {1} min · hospital confirming", [dest.km.toStringAsFixed(0), RoutingEngine.eta(dest.km)]),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF333333),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
              SizedBox(height: height*0.018,),
              BigButton(label: "Open in Maps",color: const Color(0xFF2E3790),icon: Icons.navigation_rounded,onTap: () => onMaps(d.phc.lat, d.phc.lng, dest.lat, dest.lng),),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _stop(BuildContext context,IconData icon,Color color,String label,String place){
  return Row(
    children: [
      Icon(icon,color: color,size: Responsive.icon(context, 24),),
      const SizedBox(width: 10,),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr(label),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF777777),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 11)),),
          Text(tr(place),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF333333),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 17)),),
        ],
      ),
    ],
  );
}
