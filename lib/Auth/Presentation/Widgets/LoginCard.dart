import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';

// white card with the phone field, the password field, the error line and the sign-in button. The page keeps the values.
class LoginCard extends StatelessWidget {
  final TextEditingController phoneController;
  final TextEditingController passwordController;
  final FocusNode passwordFocus;
  final bool showPassword;
  final String? error;
  final bool loading;
  final VoidCallback onSignIn;
  final VoidCallback onTogglePassword;
  const LoginCard({super.key,required this.phoneController,required this.passwordController,required this.passwordFocus,required this.showPassword,required this.error,required this.loading,required this.onSignIn,required this.onTogglePassword});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: const BoxDecoration(color: Colors.white,boxShadow: [BoxShadow(color: Color(0x182E3790),blurRadius: 30,offset: Offset(0, 10))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(context, "Phone number"),
          _phoneField(context, phoneController, passwordFocus),
          const SizedBox(height: 16,),
          _label(context, "Password"),
          _passwordField(context, passwordController, passwordFocus, showPassword, onSignIn, onTogglePassword),
          if(error != null) const SizedBox(height: 12,),
          if(error != null) _errorLine(context, error!),
          const SizedBox(height: 18,),
          BigButton(label: loading ? "Signing in..." : "Sign in",color: const Color(0xFF2E3790),trailingSvg: "assets/svg/ic_arrow_white.svg",onTap: loading ? null : onSignIn,),
        ],
      ),
    );
  }
}

Widget _label(BuildContext context,String text){
  return Padding(
    padding: const EdgeInsets.only(left: 2,bottom: 6),
    child: Text(tr(text),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
  );
}

Widget _phoneField(BuildContext context,TextEditingController controller,FocusNode next){
  return Row(
    children: [
      Container(
        height: 50,width: 56,
        alignment: Alignment.center,
        color: const Color(0xFFECEFFD),
        child: Text("+91",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
      ),
      Expanded(
        child: SizedBox(
          height: 50,
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r"[0-9 ]")),LengthLimitingTextInputFormatter(11)],
            onSubmitted: (_) => next.requestFocus(),
            style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 16),letterSpacing: 0.5),
            decoration: _inputDecoration(context, "90000 00001"),
          ),
        ),
      ),
    ],
  );
}

Widget _passwordField(BuildContext context,TextEditingController controller,FocusNode focus,bool show,VoidCallback onDone,VoidCallback onToggle){
  return SizedBox(
    height: 50,
    child: TextField(
      controller: controller,
      focusNode: focus,
      obscureText: !show,
      obscuringCharacter: "●",
      keyboardType: TextInputType.visiblePassword,
      textInputAction: TextInputAction.done,
      autocorrect: false,
      enableSuggestions: false,
      onSubmitted: (_) => onDone(),
      style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 16),letterSpacing: show ? 0.5 : 3),
      decoration: _inputDecoration(context, "●●●●●●●●").copyWith(
        suffixIcon: InkWell(onTap: onToggle,child: SizedBox(width: 48,child: Center(child: SvgPicture.asset(show ? "assets/svg/ic_eye_off.svg" : "assets/svg/ic_eye.svg",height: 20,)))),
      ),
    ),
  );
}

InputDecoration _inputDecoration(BuildContext context,String hint){
  return InputDecoration(
    filled: true,
    fillColor: const Color(0xFFF6F7FB),
    hintText: hint,
    hintStyle: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFB4B8CA),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 16)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14,vertical: 14),
    enabledBorder: const OutlineInputBorder(borderRadius: BorderRadius.zero,borderSide: BorderSide(color: Color(0xFFF6F7FB))),
    focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.zero,borderSide: BorderSide(color: Color(0xFF2E3790),width: 1.5)),
  );
}

Widget _errorLine(BuildContext context,String text){
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 10),
    color: const Color(0xFFFFE9E9),
    child: Text(tr(text),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFC73E3E),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
  );
}