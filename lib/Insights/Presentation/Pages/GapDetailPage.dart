import 'package:flutter/material.dart';
import 'package:matri_kavach/Helpers/AppText.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Insights/Domain/ResourceGaps.dart';
import 'package:matri_kavach/Insights/Presentation/Pages/InsightsPage.dart';

// one hospital's month, item by item: said no, not known, and shifts with no check-in kept apart
class GapDetailPage extends StatelessWidget {
  final GapFacility facility;
  const GapDetailPage({super.key,required this.facility});

  @override
  Widget build(BuildContext context) {
    List<String> order = ["review", "insufficient", "schedule", "ok"];
    List<GapItem> items = [...facility.items]..sort((a, b) => order.indexOf(a.flag).compareTo(order.indexOf(b.flag)));
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: SafeArea(
        child: Column(
          children: [
            _appBar(context, facility),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(trf("Checked in {0} of {1} shifts. A shift with no check-in is missing, not a shortage.", [facility.updated, facility.expected]),style: AppText.small(context),),
                    const SizedBox(height: 10,),
                    Container(
                      color: Colors.white,
                      child: Column(
                        children: [
                          for(int i = 0; i < items.length; i++) _itemRow(context, items[i], i > 0),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12,),
                    Text(tr("Ask the labour room lead whether each no was equipment, staff or a wrong entry before acting."),style: AppText.small(context),),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _appBar(BuildContext context,GapFacility f){
  return Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(4, 4, 16, 12),
    child: Row(
      children: [
        IconButton(onPressed: () => Navigator.pop(context),icon: const Icon(Icons.arrow_back_rounded,color: Color(0xFF1B1F4B),),),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(f.name,style: AppText.heading(context),),
              Text(tr(flagText(f.flag)),style: AppText.small(context, color: flagColor(f.flag),weight: FontWeight.w700),),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _itemRow(BuildContext context,GapItem i,bool line){
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 10),
    decoration: BoxDecoration(border: line ? const Border(top: BorderSide(color: Color(0xFFF6F7FB),width: 2)) : null),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(tr(i.label),style: AppText.body(context),)),
            Text(i.known == 0 ? "\u2013" : trf("no in {0} of {1}", [i.unavailable, i.known]),style: AppText.body(context, color: i.flag == "review" ? const Color(0xFFC73E3E) : const Color(0xFF1B1F4B),weight: FontWeight.w700),),
          ],
        ),
        const SizedBox(height: 2,),
        Text(trf("{0} not known · {1} no check-in · {2}", [i.unknown, i.missing, tr(flagText(i.flag))]),style: AppText.small(context),),
      ],
    ),
  );
}
