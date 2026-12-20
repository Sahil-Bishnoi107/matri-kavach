import 'package:flutter/material.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Referral/Domain/Checklists.dart';

class ArrivalOutcomeCard extends StatefulWidget {
  final Emergency emergency;
  final void Function(int arrival,bool? everythingReady,String? missingItem,String? outcome) onSubmit;
  const ArrivalOutcomeCard({super.key,required this.emergency,required this.onSubmit});

  @override
  State<ArrivalOutcomeCard> createState() => _ArrivalOutcomeCardState();
}

class _ArrivalOutcomeCardState extends State<ArrivalOutcomeCard> {
  int? arrival;
  bool? ready;
  bool notChecked = false;
  String? missing;
  String? outcome;

  @override
  Widget build(BuildContext context) {
    bool canSubmit = arrival != null && (arrival != 1 || ((ready != null || notChecked) && outcome != null && (ready != false || missing != null)));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr("Close the loop"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF333333),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
          const SizedBox(height: 12,),
          _question(context, "Did she arrive?"),
          Wrap(spacing: 8,runSpacing: 8,children: [
            _option(context, "1 Yes", arrival == 1, () => setState(() { arrival = 1; })),
            _option(context, "2 No", arrival == 2, () => setState(() { arrival = 2; })),
            _option(context, "3 Transferred", arrival == 3, () => setState(() { arrival = 3; })),
          ],),
          if(arrival == 1) const SizedBox(height: 14,),
          if(arrival == 1) _question(context, "Was everything ready?"),
          if(arrival == 1) Wrap(spacing: 8,runSpacing: 8,children: [
            _option(context, "Yes", ready == true, () => setState(() { ready = true; notChecked = false; missing = null; })),
            _option(context, "No", ready == false, () => setState(() { ready = false; notChecked = false; })),
            _option(context, "Not checked", notChecked, () => setState(() { ready = null; notChecked = true; missing = null; })),
          ],),
          if(arrival == 1 && ready == false) const SizedBox(height: 10,),
          if(arrival == 1 && ready == false) _question(context, "Which item was missing?"),
          if(arrival == 1 && ready == false) Wrap(spacing: 8,runSpacing: 8,children: [
            for(String id in widget.emergency.requires) _option(context, Checklists.item(id).short, missing == Checklists.item(id).short, () => setState(() { missing = Checklists.item(id).short; })),
          ],),
          if(arrival == 1) const SizedBox(height: 14,),
          if(arrival == 1) _question(context, "Outcome"),
          if(arrival == 1) Wrap(spacing: 8,runSpacing: 8,children: [
            _option(context, "1 Delivered / treated", outcome == "Delivered", () => setState(() { outcome = "Delivered"; })),
            _option(context, "2 Other", outcome == "Other", () => setState(() { outcome = "Other"; })),
          ],),
          const SizedBox(height: 16,),
          BigButton(label: "Submit and close case",color: const Color(0xFF2E3790),icon: Icons.task_alt_rounded,onTap: canSubmit ? _onSubmit : null,),
        ],
      ),
    );
  }

  void _onSubmit(){
    widget.onSubmit(arrival!, ready, missing, outcome);
  }
}

Widget _question(BuildContext context,String text){
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(tr(text),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF777777),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),),
  );
}

Widget _option(BuildContext context,String label,bool selected,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.zero,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14,vertical: 10),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFF2E3790) : const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.zero,
        border: Border.all(color: selected ? const Color(0xFF2E3790) : const Color(0xFFE3E6F0)),
      ),
      child: Text(tr(label),style: TextStyle(fontFamily: Fonts.nunito,color: selected ? Colors.white : const Color(0xFF333333),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
    ),
  );
}
