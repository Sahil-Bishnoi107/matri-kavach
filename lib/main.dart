import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/Home/Presentation/Pages/SplashPage.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralBloc.dart';
import 'package:matri_kavach/ServiceLocator.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  initServiceLocator();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent,statusBarIconBrightness: Brightness.dark));
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => sl<DistrictBloc>()),
        BlocProvider(create: (context) => sl<ReferralBloc>()),
      ],
      child: const MaterialApp(
        title: "Matri-Kavach",
        debugShowCheckedModeBanner: false,
        home: SplashPage(),
      ),
    );
  }
}
