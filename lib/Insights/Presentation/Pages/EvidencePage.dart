import 'package:flutter/material.dart';
import 'package:matri_kavach/Helpers/AppText.dart';
import 'package:matri_kavach/Helpers/Lang.dart';

// read-only evidence from the earlier WhatsApp version; each card keeps its own label so a testimonial is never read as a field pilot
class EvidencePage extends StatelessWidget {
  const EvidencePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: SafeArea(
        child: Column(
          children: [
            _appBar(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _card(context, "01", "Frontline feedback", "One ANM interview · WhatsApp version", "Finding a ready hospital at night", "After trying the earlier version, an ANM with seven years of experience said it was easy to pick an emergency and enter a few details. She felt knowing which hospital is ready could cut repeated phone calls.", "Telugu interview, English summary (paraphrase). One person: this shows ease of use, not time saved."),
                    const SizedBox(height: 8,),
                    _reviewCard(context),
                    const SizedBox(height: 8,),
                    _card(context, "03", "Single phone test", "WhatsApp version · separate phones", "A backup confirmed after a no", "After the district hospital said no, a second hospital confirmed in about a minute.", "One test run. It is not part of any median time."),
                    const SizedBox(height: 8,),
                    _card(context, "04", "Simulation", "20,000 simulated night emergencies", "First hospital ready: 52% to 97% (simulation)", "Modelled time to a ready hospital fell from 131 to 63 minutes (simulation).", "These are model results, not results from real referrals."),
                    const SizedBox(height: 12,),
                    Text(tr("Next step: a 90-day district pilot to measure delays and repeat transfers."),style: AppText.small(context),),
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

Widget _appBar(BuildContext context){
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
              Text(tr("Validation and evidence"),style: AppText.heading(context),),
              Text(tr("WhatsApp version · earlier evidence"),style: AppText.small(context),),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _card(BuildContext context,String no,String badge,String source,String title,String summary,String limit){
  return Container(
    width: double.infinity,
    color: Colors.white,
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("$no  ${tr(badge).toUpperCase()}",style: AppText.label(context, color: const Color(0xFF2E3790)),),
        Text(tr(source),style: AppText.small(context),),
        const SizedBox(height: 6,),
        Text(tr(title),style: AppText.title(context),),
        const SizedBox(height: 4,),
        Text(tr(summary),style: AppText.body(context),),
        const SizedBox(height: 6,),
        Text(tr(limit),style: AppText.small(context, color: const Color(0xFFB45309)),),
      ],
    ),
  );
}

Widget _reviewCard(BuildContext context){
  List<String> items = ["Postpartum haemorrhage", "Eclampsia", "Obstructed labour", "Antepartum haemorrhage", "Sepsis", "Newborn emergencies"];
  return Container(
    width: double.infinity,
    color: Colors.white,
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("02  ${tr("Team clinical review").toUpperCase()}",style: AppText.label(context, color: const Color(0xFF2E3790)),),
        Text(tr("Reported by team · signed 7 Nov 2026 · WhatsApp version"),style: AppText.small(context),),
        const SizedBox(height: 6,),
        Text(tr("Six readiness checklists"),style: AppText.title(context),),
        const SizedBox(height: 4,),
        Text(tr("Moulvi Gufran, the team's clinical partner, wrote and signed the six emergency readiness checklists, and reviewed the staff messages and the summary sent to the receiving doctor."),style: AppText.body(context),),
        const SizedBox(height: 6,),
        for(String i in items) Text("\u2022 ${tr(i)}",style: AppText.small(context, color: const Color(0xFF1B1F4B)),),
        const SizedBox(height: 6,),
        Text(tr("Review of this app version: not done yet."),style: AppText.small(context, color: const Color(0xFFB45309)),),
        Text(tr("A team review, not an independent specialist or hospital approval."),style: AppText.small(context, color: const Color(0xFFB45309)),),
      ],
    ),
  );
}
