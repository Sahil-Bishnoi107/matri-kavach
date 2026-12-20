import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:matri_kavach/Auth/Presentation/Widgets/SignOutButton.dart';
import 'package:matri_kavach/Helpers/AppText.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Insights/Data/InsightsRepo.dart';
import 'package:matri_kavach/Insights/Domain/Impact.dart';
import 'package:matri_kavach/Insights/Domain/ResourceGaps.dart';
import 'package:matri_kavach/Insights/Presentation/Bloc/InsightsBloc.dart';
import 'package:matri_kavach/Insights/Presentation/Bloc/InsightsEvents.dart';
import 'package:matri_kavach/Insights/Presentation/Bloc/InsightsStates.dart';
import 'package:matri_kavach/Insights/Presentation/Pages/EvidencePage.dart';
import 'package:matri_kavach/Insights/Presentation/Pages/GapDetailPage.dart';
import 'package:matri_kavach/Insights/Presentation/Widgets/RoiSection.dart';
import 'package:matri_kavach/Language/Presentation/Widgets/LangSwitch.dart';
import 'package:matri_kavach/ServiceLocator.dart';

// The district officer's home: what happened to referrals, which hospital needs a follow-up, and whether a subscription pays
class InsightsPage extends StatefulWidget {
  const InsightsPage({super.key});

  @override
  State<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends State<InsightsPage> {
  String source = "sample";
  int tab = 0;
  bool copying = false;
  int sourceRevision = 0;

  @override
  void initState() {
    super.initState();
    BlocProvider.of<InsightsBloc>(context).add(LoadInsightsEvent(source: source));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: SafeArea(
        child: Column(
          children: [
            _header(context, _openEvidence),
            _sourceSwitch(context, source, _onSample, _onLive),
            _tabs(context, tab, _onTab),
            Expanded(
              child: BlocBuilder<InsightsBloc, InsightsStates>(
                builder: (context, state) {
                  if (state is LoadingInsightsState || state is InitialInsightsState) {
                    return const Center(child: CircularProgressIndicator(color: Color(0xFF2E3790),));
                  } else if (state is LoadedInsightsState) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sourceLine(context, state.impact),
                          const SizedBox(height: 12,),
                          if(tab == 0) _impact(context, state.impact),
                          if(tab == 1) _gaps(context, state.gaps, copying, _openFacility, _onCopyCsv),
                          if(tab == 2) const RoiSection(),
                        ],
                      ),
                    );
                  } else if (state is ErrorInsightsState) {
                    return _error(context, state.statusCode, _onRetry);
                  }
                  return Center(child: Text(tr("Failed to load the report")));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onSample(){
    if(source == "sample"){return;}
    setState(() {sourceRevision++; source = "sample";});
    BlocProvider.of<InsightsBloc>(context).add(LoadInsightsEvent(source: source));
  }

  void _onLive(){
    if(source == "live"){return;}
    setState(() {sourceRevision++; source = "live";});
    BlocProvider.of<InsightsBloc>(context).add(LoadInsightsEvent(source: source));
  }

  void _onRetry(){
    BlocProvider.of<InsightsBloc>(context).add(LoadInsightsEvent(source: source));
  }

  void _onTab(int t){
    setState(() {tab = t;});
  }

  void _openEvidence(){
    Navigator.push(context, MaterialPageRoute(builder: (_) => const EvidencePage()));
  }

  void _openFacility(GapFacility f){
    Navigator.push(context, MaterialPageRoute(builder: (_) => GapDetailPage(facility: f)));
  }

  // the CSV goes on the clipboard, ready to paste into a spreadsheet or a message
  Future<void> _onCopyCsv()async{
    if(copying){return;}
    int revision = sourceRevision;
    setState(() {copying = true;});
    var res = await sl<InsightsRepo>().getGapsCsv(source);
    if(!mounted){return;}
    setState(() {copying = false;});
    // the source was switched, or the page left, while the CSV was loading: drop it
    if(revision != sourceRevision || ModalRoute.of(context)?.isCurrent != true){return;}
    if(res.statusCode != 200){
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr("Report not copied. Check the internet and try again."))));
      return;
    }
    await Clipboard.setData(ClipboardData(text: res.data));
    if(!mounted){return;}
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr("Report copied. Paste it into a spreadsheet."))));
  }
}

Widget _header(BuildContext context,VoidCallback onEvidence){
  return Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            SignOutButton(),
            Spacer(),
            LangSwitch(),
          ],
        ),
        const SizedBox(height: 10,),
        Text(tr("District report"),style: AppText.heading(context),),
        Row(
          children: [
            Expanded(child: Text(tr("Devgarh district · read only"),style: AppText.small(context),)),
            InkWell(
              onTap: onEvidence,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(tr("View evidence"),style: AppText.small(context, color: const Color(0xFF2E3790),weight: FontWeight.w700),),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _sourceSwitch(BuildContext context,String source,VoidCallback onSample,VoidCallback onLive){
  return Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
    child: Row(
      children: [
        _choice(context, "Sample month · Nov 2026", source == "sample", onSample),
        const SizedBox(width: 8,),
        _choice(context, "This month", source == "live", onLive),
      ],
    ),
  );
}

Widget _choice(BuildContext context,String label,bool selected,VoidCallback onTap){
  return Expanded(
    child: InkWell(
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        color: selected ? const Color(0xFF2E3790) : const Color(0xFFECEFFD),
        child: Text(tr(label),style: AppText.small(context, color: selected ? Colors.white : const Color(0xFF2E3790),weight: FontWeight.w700),),
      ),
    ),
  );
}

Widget _tabs(BuildContext context,int tab,void Function(int) onTab){
  List<String> names = ["Impact", "Gaps", "Return"];
  return Container(
    color: Colors.white,
    child: Row(
      children: [
        for(int i = 0; i < names.length; i++) Expanded(
          child: InkWell(
            onTap: () => onTab(i),
            child: Container(
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: tab == i ? const Color(0xFF2E3790) : Colors.transparent,width: 2))),
              child: Text(tr(names[i]),style: AppText.body(context, color: tab == i ? const Color(0xFF2E3790) : const Color(0xFF6B7080),weight: FontWeight.w700),),
            ),
          ),
        ),
      ],
    ),
  );
}

// period, source and time of the numbers, above everything else
Widget _sourceLine(BuildContext context,Impact i){
  DateFormat f = DateFormat("d MMM");
  DateTime from = i.from.add(const Duration(hours: 5,minutes: 30));
  DateTime to = i.to.add(const Duration(hours: 5,minutes: 30)).subtract(const Duration(days: 1));
  String when = DateFormat("d MMM HH:mm").format(i.asOf.toLocal());
  String text = i.source == "sample"
      ? trf("Sample month, not real referrals · {0} to {1}", [f.format(from), f.format(to)])
      : trf("Live · {0} to {1} · updated {2}", [f.format(from), f.format(to), when]);
  return Text(text,style: AppText.small(context, color: i.source == "sample" ? const Color(0xFFB45309) : const Color(0xFF6B7080)),);
}

String _duration(double? sec){
  if(sec == null){return "\u2013";}
  int s = sec.round();
  if(s < 60){return "${s}s";}
  return "${s ~/ 60}m ${s % 60}s";
}

String _pct(double? r){
  if(r == null){return "";}
  return "${(r * 100).toStringAsFixed(0)}%";
}

Widget _impact(BuildContext context,Impact i){
  bool noAsks = i.source == "live" && i.trackingStarts == null;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          _stat(context, "Sent referrals", "${i.sent}", i.cancelledAfterSend > 0 ? trf("{0} cancelled after sending", [i.cancelledAfterSend]) : "", null),
          const SizedBox(width: 8,),
          _stat(context, "Confirmed", i.sent == 0 ? tr("No eligible records") : trf("{0} of {1}", [i.confirmed, i.sent]), _pct(i.confirmedRate), null),
        ],
      ),
      const SizedBox(height: 8,),
      Row(
        children: [
          _stat(context, "Median time to confirm", i.confirmSec.n == 0 ? tr("No eligible records") : _duration(i.confirmSec.median), i.confirmSec.n == 0 ? "" : trf("Slowest 10%: over {0} · {1} cases", [_duration(i.confirmSec.p90), i.confirmSec.n]), null),
          const SizedBox(width: 8,),
          _stat(context, "Not confirmed", "${i.unconfirmed}", i.stillOpen > 0 ? trf("{0} still open", [i.stillOpen]) : "", i.unconfirmed > 0 ? const Color(0xFFC73E3E) : null),
        ],
      ),
      const SizedBox(height: 8,),
      Row(
        children: [
          _stat(context, "Rerouted", "${i.rerouted}", trf("{0} confirmed after reroute", [i.confirmedAfterReroute]), null),
          const SizedBox(width: 8,),
          _stat(context, "Hospital said no", noAsks ? tr("Tracking starts with the next referral") : (i.answered == 0 ? tr("No eligible records") : trf("{0} of {1} replies", [i.declined, i.answered])), noAsks ? "" : trf("{0} asks not answered", [i.unanswered]), null),
        ],
      ),
      const SizedBox(height: 8,),
      Row(
        children: [
          _stat(context, "Not ready on arrival", i.readyYes + i.readyNo == 0 ? tr("No eligible records") : trf("{0} of {1}", [i.readyNo, i.readyYes + i.readyNo]), i.readyUnknown > 0 ? trf("{0} not known", [i.readyUnknown]) : "", i.readyNo > 0 ? const Color(0xFFC73E3E) : null),
          const SizedBox(width: 8,),
          _stat(context, "Shift check-ins", i.expectedShifts == 0 ? tr("No eligible records") : trf("{0} of {1}", [i.updatedShifts, i.expectedShifts]), _pct(i.shiftCompliance), null),
        ],
      ),
      const SizedBox(height: 16,),
      Text(tr("HOW THEY ENDED"),style: AppText.label(context),),
      const SizedBox(height: 6,),
      Container(
        color: Colors.white,
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            _endRow(context, "Closed", i.closed),
            _endRow(context, "Discharged", i.discharged),
            _endRow(context, "Transferred on", i.transferred),
            _endRow(context, "Did not arrive", i.notArrived),
            _endRow(context, "Cancelled after sending", i.cancelledAfterSend),
            _endRow(context, "Still open", i.stillOpen),
          ],
        ),
      ),
    ],
  );
}

Widget _stat(BuildContext context,String label,String value,String note,Color? color){
  return Expanded(
    child: Container(
      constraints: const BoxConstraints(minHeight: 92),
      padding: const EdgeInsets.all(12),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr(label),style: AppText.small(context),),
          const SizedBox(height: 4,),
          Text(value,style: AppText.title(context, color: color ?? const Color(0xFF1B1F4B),weight: FontWeight.w700),),
          if(note.isNotEmpty) const SizedBox(height: 2,),
          if(note.isNotEmpty) Text(note,style: AppText.small(context),),
        ],
      ),
    ),
  );
}

Widget _endRow(BuildContext context,String label,int n){
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(child: Text(tr(label),style: AppText.body(context, weight: FontWeight.w500),)),
        Text("$n",style: AppText.body(context, weight: FontWeight.w700),),
      ],
    ),
  );
}

String flagText(String flag){
  if(flag == "review"){return "Needs a follow-up";}
  if(flag == "insufficient"){return "Not enough check-ins";}
  if(flag == "schedule"){return "No shifts to check yet";}
  return "No gaps found";
}

Color flagColor(String flag){
  if(flag == "review"){return const Color(0xFFC73E3E);}
  if(flag == "insufficient" || flag == "schedule"){return const Color(0xFFB45309);}
  return const Color(0xFF15803D);
}

String _fullText(GapFacility f){
  if(f.fullCount == 0){return tr("Never full");}
  return trf("Full {0} times, {1}h {2}m in all", [f.fullCount, f.fullMinutes ~/ 60, f.fullMinutes % 60]);
}

Widget _gaps(BuildContext context,ResourceGaps g,bool copying,void Function(GapFacility) onOpen,VoidCallback onCopy){
  // follow-ups first, then hospitals without enough data, then the rest
  List<String> order = ["review", "insufficient", "schedule", "ok"];
  List<GapFacility> list = [...g.facilities]..sort((a, b) => order.indexOf(a.flag).compareTo(order.indexOf(b.flag)));
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(tr("A missed check-in is counted as missing, never as a shortage."),style: AppText.small(context),),
      const SizedBox(height: 10,),
      for(GapFacility f in list) _facilityTile(context, f, () => onOpen(f)),
      const SizedBox(height: 8,),
      InkWell(
        onTap: copying ? null : onCopy,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          color: const Color(0xFF2E3790),
          child: Text(tr(copying ? "Copying..." : "Copy report (CSV)"),style: AppText.body(context, color: Colors.white,weight: FontWeight.w700),),
        ),
      ),
    ],
  );
}

Widget _facilityTile(BuildContext context,GapFacility f,VoidCallback onTap){
  List<GapItem> flagged = f.flagged;
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: InkWell(
      onTap: onTap,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(f.name,style: AppText.title(context),)),
                      Text(tr(flagText(f.flag)),style: AppText.small(context, color: flagColor(f.flag),weight: FontWeight.w700),),
                    ],
                  ),
                  const SizedBox(height: 4,),
                  Text(trf("Checked in {0} of {1} shifts", [f.updated, f.expected]),style: AppText.small(context),),
                  Text(_fullText(f),style: AppText.small(context),),
                  if(f.flag != "insufficient") for(GapItem i in flagged.take(3)) Text(trf("{0}: no in {1} of {2} answers", [tr(i.label), i.unavailable, i.known]),style: AppText.small(context, color: const Color(0xFFC73E3E)),),
                ],
              ),
            ),
            const SizedBox(width: 8,),
            const Icon(Icons.chevron_right_rounded,color: Color(0xFF6B7080),),
          ],
        ),
      ),
    ),
  );
}

Widget _error(BuildContext context,int code,VoidCallback onRetry){
  String text = code == 401 ? "Signed out. Sign in again." : (code == 403 ? "Only the district officer can see this report." : "Could not load the report. Check the internet and try again.");
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr(text),textAlign: TextAlign.center,style: AppText.body(context),),
          const SizedBox(height: 12,),
          if(code != 401 && code != 403) InkWell(
            onTap: onRetry,
            child: Container(
              height: 48,width: 160,
              alignment: Alignment.center,
              color: const Color(0xFF2E3790),
              child: Text(tr("Try again"),style: AppText.body(context, color: Colors.white,weight: FontWeight.w700),),
            ),
          ),
        ],
      ),
    ),
  );
}
