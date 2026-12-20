import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:matri_kavach/Insights/Data/InsightsRepo.dart';
import 'package:matri_kavach/Insights/Presentation/Bloc/InsightsBloc.dart';
import 'package:matri_kavach/Insights/Presentation/Pages/InsightsPage.dart';
import 'package:matri_kavach/ServiceLocator.dart';
import 'package:matri_kavach/Auth/Domain/Account.dart';
import 'package:matri_kavach/Auth/Presentation/Bloc/AuthBloc.dart';
import 'package:matri_kavach/Auth/Presentation/Bloc/AuthEvents.dart';
import 'package:matri_kavach/Auth/Presentation/Bloc/AuthStates.dart';
import 'package:matri_kavach/Auth/Presentation/Widgets/LoginCard.dart';
import 'package:matri_kavach/Driver/Presentation/Pages/DriverPage.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/LabourRoom/Presentation/Pages/LabourHomePage.dart';
import 'package:matri_kavach/Language/Presentation/Widgets/LangSwitch.dart';
import 'package:matri_kavach/Networking/Url.dart';
import 'package:matri_kavach/Nurse/Presentation/Pages/NurseHomePage.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  TextEditingController phoneController = TextEditingController();
  TextEditingController passwordController = TextEditingController();
  FocusNode passwordFocus = FocusNode();
  bool showPassword = false;
  String? error;

  @override
  void dispose() {
    phoneController.dispose();
    passwordController.dispose();
    passwordFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: BlocConsumer<AuthBloc, AuthStates>(
        listener: _onAuthState,
        builder: (context, state) {
          bool loading = state is LoadingAuthState;
          String? shown = error ?? (state is ErrorAuthState ? state.message : null);
          return Stack(
            children: [
              _band(height, width),
              SafeArea(
                child: Column(
                  children: [
                    SizedBox(height: height*0.01,),
                    _topRow(width, context),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(horizontal: width*0.05),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 440),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(height: height*0.05,),
                                _title(width, context),
                                SizedBox(height: height*0.07,),
                                LoginCard(phoneController: phoneController,passwordController: passwordController,passwordFocus: passwordFocus,showPassword: showPassword,error: shown,loading: loading,onSignIn: _onSignIn,onTogglePassword: _onTogglePassword,),
                                SizedBox(height: height*0.025,),
                                _helpLine(context),
                                SizedBox(height: height*0.02,),
                                _buildLine(context),
                                SizedBox(height: height*0.03,),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _onSignIn(){
    String phone = phoneController.text.replaceAll(" ", "");
    String password = passwordController.text;
    if(phone.length != 10){ setState(() {error = "Enter the 10-digit phone number";}); return; }
    if(password.isEmpty){ setState(() {error = "Enter your password";}); return; }
    setState(() {error = null;});
    FocusScope.of(context).unfocus();
    BlocProvider.of<AuthBloc>(context).add(LoginEvent(phone: phone,password: password));
  }

  void _onTogglePassword(){
    setState(() {showPassword = !showPassword;});
  }

  void _onAuthState(BuildContext context,AuthStates state){
    if(state is ErrorAuthState){ passwordController.clear(); }
    if(state is! LoggedInAuthState){return;}
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => homeFor(state.account)));
  }
}

// signs out (the saved token is removed) and goes back to the login screen, closing every page on the way
void logOut(BuildContext context){
  BlocProvider.of<AuthBloc>(context).add(LogoutEvent());
  Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginPage()), (r) => false);
}

// each role has its own home: the nurse, a hospital's labour room, an ambulance, the district officer (reports only, no calls)
Widget homeFor(Account a){
  if(a.isLabour && a.facilityId != null){return LabourHomePage(facilityId: a.facilityId!);}
  if(a.isAmbulance){return const DriverPage();}
  if(a.isDistrict){return BlocProvider(create: (context) => InsightsBloc(sl<InsightsRepo>()),child: const InsightsPage());}
  return const NurseHomePage();
}

// light blue band across the top with the logo shapes in its corner
Widget _band(double height,double width){
  return Container(
    height: height*0.34,width: width,
    color: const Color(0xFFECEFFD),
    alignment: Alignment.bottomRight,
    child: SvgPicture.asset("assets/svg/form_band.svg",height: height*0.2,),
  );
}

Widget _topRow(double width,BuildContext context){
  return Padding(
    padding: EdgeInsets.symmetric(horizontal: width*0.05),
    child: Row(
      children: [
        SvgPicture.asset("assets/svg/logo.svg",height: 34,),
        const SizedBox(width: 8,),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Kavach",style: TextStyle(fontFamily: Fonts.outfit,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 20),height: 1,letterSpacing: -0.4),),
            Text(tr("for mothers"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12),height: 1.1),),
          ],
        ),
        const Spacer(),
        const LangSwitch(),
      ],
    ),
  );
}

Widget _title(double width,BuildContext context){
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(tr("Sign in"),style: TextStyle(fontFamily: Fonts.outfit,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 34),letterSpacing: -0.6,height: 1.1),),
      const SizedBox(height: 6,),
      SizedBox(width: width*0.55,child: Text(tr("Use the phone number and password your district office gave you."),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF4A5090),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 14),height: 1.35),)),
    ],
  );
}

// which app build and which server this is, so a screen recording can be matched to the code
Widget _buildLine(BuildContext context){
  return Center(child: Text("v$appVersion · $buildRef · ${Uri.parse(apiUrl).host}",style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF9096AD),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 11)),));
}

Widget _helpLine(BuildContext context){
  return Center(child: Text(tr("Forgot your password? Ask the district office to reset it."),textAlign: TextAlign.center,style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 12)),));
}