import 'package:flutter/material.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';

// one test account per role: label, phone, and what signing in opens
List<(String, String, String)> testAccounts = [
  ("Nurse", "9000000001", "Nurse at PHC Rampur. Opens the nurse's home: pick an emergency, see the ready hospital and send the mother."),
  ("Labour room", "9000000003", "Labour room at DH Devgarh. Opens the labour room: answer incoming mothers, check in for the shift and mark the room full."),
  ("Ambulance", "9000000006", "108 Ambulance 1. Opens the driver's screen with the trip the ambulance is sent on."),
  ("District", "9000000020", "District officer, Devgarh. Opens the district report: referrals, gaps by hospital, cost and return, and evidence."),
];

// sliding role switch on the login screen; the page keeps which one is picked
class TestAccountSlider extends StatelessWidget {
  final int? selected;
  final bool enabled;
  final void Function(int) onSelect;
  const TestAccountSlider({super.key,required this.selected,required this.enabled,required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _line(context),
        const SizedBox(height: 10,),
        Container(
          height: 40,
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(color: Colors.white,boxShadow: [BoxShadow(color: Color(0x142E3790),blurRadius: 18,offset: Offset(0, 6))]),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment(selected == null ? -1 : -1 + 2 * selected! / (testAccounts.length - 1), 0),
                child: FractionallySizedBox(
                  widthFactor: 1 / testAccounts.length,heightFactor: 1,
                  child: AnimatedOpacity(duration: const Duration(milliseconds: 150),opacity: selected == null ? 0 : 1,child: Container(decoration: const BoxDecoration(color: Color(0xFF2E3790),boxShadow: [BoxShadow(color: Color(0x332E3790),blurRadius: 8,offset: Offset(0, 3))]),)),
                ),
              ),
              Row(
                children: [
                  for(int i = 0; i < testAccounts.length; i++) Expanded(
                    child: InkWell(
                      onTap: enabled ? () => onSelect(i) : null,
                      child: Center(child: AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 180),style: TextStyle(fontFamily: Fonts.nunito,color: selected == i ? Colors.white : const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 11)),child: Text(tr(testAccounts[i].$1),maxLines: 1,))),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8,),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: Text(
            selected == null ? tr("Pick a role to fill in its account, then tap Sign in.") : tr(testAccounts[selected!].$3),
            key: ValueKey(selected),
            style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF4A5090),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 11),height: 1.35),
          ),
        ),
      ],
    );
  }
}

Widget _line(BuildContext context){
  return Row(
    children: [
      const Expanded(child: Divider(color: Color(0xFFDDE0EA),height: 1,)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(tr("Try a test account"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 11)),),
      ),
      const Expanded(child: Divider(color: Color(0xFFDDE0EA),height: 1,)),
    ],
  );
}
