import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/Call/Data/CallPermissions.dart';
import 'package:matri_kavach/Call/Presentation/Bloc/CallBloc.dart';
import 'package:matri_kavach/Call/Presentation/Bloc/CallEvents.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictEvents.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Auth/Presentation/Bloc/AuthBloc.dart';
import 'package:matri_kavach/Auth/Presentation/Bloc/AuthEvents.dart';
import 'package:matri_kavach/Auth/Presentation/Bloc/AuthStates.dart';
import 'package:matri_kavach/Auth/Presentation/Pages/LoginPage.dart';
import 'package:matri_kavach/Home/Presentation/Widgets/SplashMark.dart';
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
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    BlocProvider.of<DistrictBloc>(context).add(LoadDistrictEvent());
    BlocProvider.of<ReferralBloc>(context).add(LoadCasesEvent());
    _start();
  }

  // the logo shows for at least 2.2 s so its animation plays out; meanwhile the saved sign-in is checked and the permission
  // dialogs come up over it. The app moves on once all three are done.
  Future<void> _start()async{
    AuthBloc auth = BlocProvider.of<AuthBloc>(context);
    Future<AuthStates> session = auth.stream.firstWhere((s) => s is LoggedInAuthState || s is LoggedOutAuthState);
    auth.add(RestoreSessionEvent());
    await Future.wait([Future.delayed(const Duration(milliseconds: 2200)), askCallPermissions(), session]);
    _goNext();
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
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned(left: width*0.077,right: width*0.077,bottom: height*0.052,child: const SplashMark()),
          Positioned(top: height*0.178,left: width*0.077,right: width*0.077,child: _wordmark(width, context)),
        ],
      ),
    );
  }

  void _goNext(){
    if(!mounted){return;}
    AuthStates st = BlocProvider.of<AuthBloc>(context).state;
    Widget next = st is LoggedInAuthState ? homeFor(st.account) : const LoginPage();
    // replace only the splash itself, so a call page already on top stays
    Navigator.of(context).replace(oldRoute: ModalRoute.of(context)!, newRoute: MaterialPageRoute(builder: (_) => next));
    // the call page opens on top of the home or login page if Answer was tapped while the app was closed
    BlocProvider.of<CallBloc>(context).add(CheckAnsweredCallEvent());
  }
}

// the words slide in line by line and the coral bar draws out
Widget _wordmark(double width,BuildContext context){
  return TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 1300),
    builder: (context, v, child) {
      double title = Curves.easeOutCubic.transform(const Interval(0.1, 0.55).transform(v));
      double sub = Curves.easeOutCubic.transform(const Interval(0.25, 0.7).transform(v));
      double bar = Curves.easeOut.transform(const Interval(0.45, 0.8).transform(v));
      double line = Curves.easeOutCubic.transform(const Interval(0.6, 1).transform(v));
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _slideIn(title, Text("Kavach",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 52),letterSpacing: -1.2,height: 1),)),
          const SizedBox(height: 6,),
          _slideIn(sub, Text(tr("for mothers"),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 19)),)),
          const SizedBox(height: 22,),
          Container(height: 4,width: 64*bar,color: const Color(0xFFFF6B6B),),
          const SizedBox(height: 22,),
          _slideIn(line, SizedBox(width: width*0.64,child: Text(tr("Every mother reaches a ready hospital, on the first try."),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 17),height: 1.4),))),
        ],
      );
    },
  );
}

Widget _slideIn(double v,Widget child){
  return Opacity(opacity: v,child: Transform.translate(offset: Offset(0, (1 - v)*16),child: child));
}