import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictEvents.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Home/Presentation/Pages/RolePickerPage.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralBloc.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralEvents.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? timer;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
    BlocProvider.of<DistrictBloc>(context).add(LoadDistrictEvent());
    BlocProvider.of<ReferralBloc>(context).add(LoadCasesEvent());
    timer = Timer(const Duration(milliseconds: 1500), _goNext);
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: const Color(0xFF15803D),
      body: Stack(
        children: [
          _bubble(-width*0.25, -width*0.2, width*0.8),
          _bubble(height*0.72, width*0.55, width*0.7),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.all(width*0.05),
                  decoration: const BoxDecoration(color: Colors.white,shape: BoxShape.circle),
                  child: SvgPicture.asset("assets/svg/logo.svg",height: height*0.08,),
                ),
                SizedBox(height: height*0.025,),
                Text("Matri-Kavach",style: TextStyle(fontFamily: Fonts.urbanist,color: Colors.white,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 32),letterSpacing: -0.4),),
                SizedBox(height: height*0.006,),
                Text("Route it. Ready it. Close it.",style: TextStyle(fontFamily: Fonts.urbanist,color: Colors.white.withValues(alpha: 0.9),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 15)),),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _goNext(){
    if(!mounted){return;}
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const RolePickerPage()));
  }
}

Widget _bubble(double top,double left,double size){
  return Positioned(
    top: top,left: left,
    child: Container(height: size,width: size,decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08),shape: BoxShape.circle),),
  );
}
