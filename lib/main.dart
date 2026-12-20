import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/Auth/Presentation/Bloc/AuthBloc.dart';
import 'package:matri_kavach/Call/Data/PushService.dart';
import 'package:matri_kavach/Call/Presentation/Bloc/CallBloc.dart';
import 'package:matri_kavach/Call/Presentation/Bloc/CallEvents.dart';
import 'package:matri_kavach/Call/Presentation/Bloc/CallStates.dart';
import 'package:matri_kavach/Call/Presentation/Pages/CallPage.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Home/Presentation/Pages/SplashPage.dart';
import 'package:matri_kavach/Language/Presentation/Bloc/LanguageBloc.dart';
import 'package:matri_kavach/Language/Presentation/Bloc/LanguageStates.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralBloc.dart';
import 'package:matri_kavach/ServiceLocator.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initServiceLocator();
  await Lang.load();
  await sl<PushService>().init();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent,statusBarIconBrightness: Brightness.dark));
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  bool callPageOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {sl<CallBloc>().add(AppResumedEvent());}
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => sl<DistrictBloc>()),
        BlocProvider(create: (context) => sl<ReferralBloc>()),
        BlocProvider(create: (context) => sl<CallBloc>()),
        BlocProvider(create: (context) => sl<LanguageBloc>()),
        BlocProvider(create: (context) => sl<AuthBloc>()),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<CallBloc, CallStates>(listener: _onCallState),
          BlocListener<LanguageBloc, LanguageStates>(listener: _onLanguage),
        ],
        child: MaterialApp(
          navigatorKey: navigatorKey,
          scaffoldMessengerKey: messengerKey,
          title: "Matri-Kavach",
          debugShowCheckedModeBanner: false,
          home: const SplashPage(),
        ),
      ),
    );
  }

  // every page reads its texts through tr(), so a language switch just rebuilds everything on screen, open pages included
  void _onLanguage(BuildContext context,LanguageStates state){
    WidgetsBinding.instance.rootElement?.visitChildren(_rebuildAll);
  }

  // a call coming in or going out opens the call screen on top of whatever page is showing
  void _onCallState(BuildContext context,CallStates state){
    print("CALL UI state ${state.runtimeType} pageOpen=$callPageOpen navigator=${navigatorKey.currentState != null}");
    if (state is ErrorCallState && !callPageOpen) {
      messengerKey.currentState?.showSnackBar(SnackBar(content: Text(state.message)));
    } else if ((state is IncomingCallState || state is OutgoingCallState || state is ConnectingCallState) && !callPageOpen) {
      callPageOpen = true;
      navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => const CallPage())).then((_) => callPageOpen = false);
    }
  }
}

void _rebuildAll(Element el){
  el.markNeedsBuild();
  el.visitChildren(_rebuildAll);
}
