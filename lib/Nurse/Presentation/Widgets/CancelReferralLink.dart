import 'package:flutter/material.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';

// a quiet red text link under the page. It asks first, and calls onConfirm only when the nurse says yes.
class CancelReferralLink extends StatelessWidget {
  final bool sent;
  final VoidCallback onConfirm;
  const CancelReferralLink({super.key,required this.sent,required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _onTap(context),
      child: Container(
        height: 56,
        alignment: Alignment.center,
        child: Text(tr("Cancel referral"),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFC73E3E),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
      ),
    );
  }

  Future<void> _onTap(BuildContext context)async{
    bool? yes = await showDialog<bool>(context: context, builder: (_) => _ConfirmCard(sent: sent));
    if(yes == true){onConfirm();}
  }
}

class _ConfirmCard extends StatelessWidget {
  final bool sent;
  const _ConfirmCard({required this.sent});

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
            Text(tr("Cancel this referral?"),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 20)),),
            const SizedBox(height: 8,),
            Text(tr(sent ? "The hospitals will stop being asked and the ambulance will be stood down. This cannot be undone." : "Nothing has been sent yet. This cannot be undone."),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 14),height: 1.35),),
            const SizedBox(height: 20,),
            BigButton(label: "Yes, cancel it",color: const Color(0xFFC73E3E),onTap: () => Navigator.pop(context, true),),
            const SizedBox(height: 10,),
            BigButton(label: "Keep referral",color: const Color(0xFF2E3790),outlined: true,onTap: () => Navigator.pop(context, false),),
          ],
        ),
      ),
    );
  }
}