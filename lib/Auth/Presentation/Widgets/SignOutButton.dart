import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:matri_kavach/Auth/Presentation/Pages/LoginPage.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';

// grey "Sign out" button for the top of a home page; it asks before signing out
class SignOutButton extends StatelessWidget {
  const SignOutButton({super.key});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => confirmSignOut(context),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        color: const Color(0xFFF6F7FB),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset("assets/svg/ic_logout.svg",height: 18,),
            const SizedBox(width: 8,),
            Text(tr("Sign out"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 14)),),
          ],
        ),
      ),
    );
  }
}

// asks first, then signs out (the saved sign-in is removed) and goes back to the login screen
Future<void> confirmSignOut(BuildContext context)async{
  bool? yes = await showDialog<bool>(context: context, builder: (_) => const _ConfirmCard());
  if(yes == true && context.mounted){logOut(context);}
}

class _ConfirmCard extends StatelessWidget {
  const _ConfirmCard();

  @override
  Widget build(BuildContext context) {
    double width = MediaQuery.of(context).size.width;
    return Dialog(
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      insetPadding: EdgeInsets.symmetric(horizontal: width*0.05),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr("Sign out?"),style: TextStyle(fontFamily: Fonts.outfit,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 20)),),
            const SizedBox(height: 8,),
            Text(tr("You will need your phone number and password to sign in again. Calls and alerts stop on this phone until then."),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 14),height: 1.35),),
            const SizedBox(height: 20,),
            BigButton(label: "Sign out",color: const Color(0xFFC73E3E),onTap: () => Navigator.pop(context, true),),
            const SizedBox(height: 10,),
            BigButton(label: "Stay signed in",color: const Color(0xFF2E3790),outlined: true,onTap: () => Navigator.pop(context, false),),
          ],
        ),
      ),
    );
  }
}