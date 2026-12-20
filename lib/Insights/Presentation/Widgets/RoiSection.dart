import 'package:flutter/material.dart';
import 'package:matri_kavach/Helpers/AppText.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Insights/Domain/RoiCalculator.dart';

// "What if?" calculator: every box is an assumption the officer can change; cash and staff time are shown side by side, losses in red
class RoiSection extends StatefulWidget {
  const RoiSection({super.key});

  @override
  State<RoiSection> createState() => _RoiSectionState();
}

class _RoiSectionState extends State<RoiSection> {
  String scenario = "base";
  TextEditingController referrals = TextEditingController();
  TextEditingController baseRate = TextEditingController();
  TextEditingController newRate = TextEditingController();
  TextEditingController journeyCost = TextEditingController();
  TextEditingController hours = TextEditingController();
  TextEditingController hourValue = TextEditingController();
  TextEditingController fee = TextEditingController();
  TextEditingController otherCost = TextEditingController();
  TextEditingController setup = TextEditingController();
  TextEditingController setupMonths = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fill(RoiCalculator.scenario(scenario));
  }

  @override
  void dispose() {
    for(TextEditingController c in _all()){c.dispose();}
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    RoiInputs? inputs = _read();
    String? problem = inputs == null ? "Fill in every box" : RoiCalculator.check(inputs);
    RoiResult? r = problem == null ? RoiCalculator.calculate(inputs!) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr("What if? These are assumptions to agree with the district, not results."),style: AppText.small(context, color: const Color(0xFFB45309)),),
        const SizedBox(height: 10,),
        Row(
          children: [
            _scenarioChip(context, "Downside", scenario == "downside", () => _onScenario("downside")),
            const SizedBox(width: 6,),
            _scenarioChip(context, "Base", scenario == "base", () => _onScenario("base")),
            const SizedBox(width: 6,),
            _scenarioChip(context, "Upside", scenario == "upside", () => _onScenario("upside")),
          ],
        ),
        const SizedBox(height: 12,),
        if(r != null) _results(context, r),
        if(problem != null) Container(width: double.infinity,padding: const EdgeInsets.all(12),color: Colors.white,child: Text(tr(problem),style: AppText.body(context, color: const Color(0xFFC73E3E)),)),
        const SizedBox(height: 16,),
        Text(tr("ASSUMPTIONS · ONE MONTH"),style: AppText.label(context),),
        const SizedBox(height: 6,),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          child: Column(
            children: [
              _field(context, "Referrals a month", "", referrals, _onEdit),
              _field(context, "Repeat transfers before", "%", baseRate, _onEdit),
              _field(context, "Repeat transfers with the app", "%", newRate, _onEdit),
              _field(context, "Cash saved per trip avoided", "\u20B9", journeyCost, _onEdit),
              _field(context, "Staff hours freed", "h", hours, _onEdit),
              _field(context, "Value of a staff hour", "\u20B9", hourValue, _onEdit),
              _field(context, "Monthly fee", "\u20B9", fee, _onEdit),
              _field(context, "District's own running cost", "\u20B9", otherCost, _onEdit),
              _field(context, "One-time setup", "\u20B9", setup, _onEdit),
              _field(context, "Setup spread over (months)", "", setupMonths, _onEdit),
            ],
          ),
        ),
        const SizedBox(height: 8,),
        Text(tr("A fixed-price ambulance contract may save no cash even when a trip is avoided: set the cash per trip to 0 to see that case."),style: AppText.small(context),),
      ],
    );
  }

  List<TextEditingController> _all() => [referrals, baseRate, newRate, journeyCost, hours, hourValue, fee, otherCost, setup, setupMonths];

  void _fill(RoiInputs i){
    referrals.text = "${i.referrals}";
    baseRate.text = _rate(i.baseRateBp);
    newRate.text = _rate(i.newRateBp);
    journeyCost.text = "${i.journeyCostPaise ~/ 100}";
    hours.text = "${i.hoursFreed}";
    hourValue.text = "${i.hourValuePaise ~/ 100}";
    fee.text = "${i.feePaise ~/ 100}";
    otherCost.text = "${i.otherCostPaise ~/ 100}";
    setup.text = "${i.setupPaise ~/ 100}";
    setupMonths.text = "${i.setupMonths}";
  }

  String _rate(int bp) => bp % 100 == 0 ? "${bp ~/ 100}" : (bp / 100).toString();

  // null when a box is empty or not a number
  RoiInputs? _read(){
    int? n = int.tryParse(referrals.text.trim());
    double? r0 = double.tryParse(baseRate.text.trim());
    double? r1 = double.tryParse(newRate.text.trim());
    double? c = double.tryParse(journeyCost.text.trim());
    int? h = int.tryParse(hours.text.trim());
    double? w = double.tryParse(hourValue.text.trim());
    double? f = double.tryParse(fee.text.trim());
    double? o = double.tryParse(otherCost.text.trim());
    double? s = double.tryParse(setup.text.trim());
    int? m = int.tryParse(setupMonths.text.trim());
    if(n == null || r0 == null || r1 == null || c == null || h == null || w == null || f == null || o == null || s == null || m == null){return null;}
    if(!r0.isFinite || !r1.isFinite || !c.isFinite || !w.isFinite || !f.isFinite || !o.isFinite || !s.isFinite){return null;}
    return RoiInputs(referrals: n,baseRateBp: (r0 * 100).round(),newRateBp: (r1 * 100).round(),journeyCostPaise: (c * 100).round(),hoursFreed: h,hourValuePaise: (w * 100).round(),feePaise: (f * 100).round(),otherCostPaise: (o * 100).round(),setupPaise: (s * 100).round(),setupMonths: m);
  }

  void _onScenario(String name){
    setState(() {
      scenario = name;
      _fill(RoiCalculator.scenario(name));
    });
  }

  void _onEdit(String _){
    setState(() {scenario = "";});
  }
}

Widget _scenarioChip(BuildContext context,String label,bool selected,VoidCallback onTap){
  return Expanded(
    child: InkWell(
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        color: selected ? const Color(0xFF2E3790) : Colors.white,
        child: Text(tr(label),style: AppText.small(context, color: selected ? Colors.white : const Color(0xFF2E3790),weight: FontWeight.w700),),
      ),
    ),
  );
}

Widget _results(BuildContext context,RoiResult r){
  Color cashColor = r.netCashPaise < 0 ? const Color(0xFFC73E3E) : const Color(0xFF15803D);
  Color econColor = r.netEconomicPaise < 0 ? const Color(0xFFC73E3E) : const Color(0xFF15803D);
  String trips = r.avoidedJourneys == r.avoidedJourneys.roundToDouble() ? r.avoidedJourneys.toStringAsFixed(0) : r.avoidedJourneys.toStringAsFixed(1);
  String breakEven = r.breakEvenJourneys == null
      ? tr("No cash break-even: a trip avoided saves no cash")
      : (r.breakEvenJourneys! > r.baselineRepeatJourneys
          ? trf("Cash break-even needs {0} trips avoided, more than the {1} repeat trips today", [r.breakEvenJourneys!, r.baselineRepeatJourneys.toStringAsFixed(0)])
          : trf("Cash break-even: {0} trips avoided a month", [r.breakEvenJourneys!]));
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          _resultBox(context, "Cash return", RoiCalculator.percent(r.cashRoiBp), trf("Net {0} a month", [RoiCalculator.rupees(r.netCashPaise)]), cashColor),
          const SizedBox(width: 8,),
          _resultBox(context, "With staff time", RoiCalculator.percent(r.economicRoiBp), trf("Net {0} a month", [RoiCalculator.rupees(r.netEconomicPaise)]), econColor),
        ],
      ),
      const SizedBox(height: 8,),
      Container(
        width: double.infinity,
        color: Colors.white,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(trf("{0} repeat trips avoided, saving {1}", [trips, RoiCalculator.rupees(r.cashBenefitPaise)]),style: AppText.body(context, weight: FontWeight.w500),),
            Text(trf("Staff time worth {0}", [RoiCalculator.rupees(r.staffValuePaise)]),style: AppText.body(context, weight: FontWeight.w500),),
            Text(trf("Total cost {0} a month", [RoiCalculator.rupees(r.totalCostPaise)]),style: AppText.body(context, weight: FontWeight.w500),),
            const SizedBox(height: 4,),
            Text(breakEven,style: AppText.small(context, color: const Color(0xFF2E3790),weight: FontWeight.w700),),
          ],
        ),
      ),
    ],
  );
}

Widget _resultBox(BuildContext context,String label,String value,String note,Color color){
  return Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr(label),style: AppText.small(context),),
          const SizedBox(height: 4,),
          Text(value,style: AppText.heading(context, color: color),),
          Text(note,style: AppText.small(context, color: color),),
        ],
      ),
    ),
  );
}

Widget _field(BuildContext context,String label,String unit,TextEditingController controller,void Function(String) onChanged){
  return Row(
    children: [
      Expanded(child: Text(tr(label),style: AppText.body(context, weight: FontWeight.w500),)),
      if(unit == "\u20B9") Text(unit,style: AppText.body(context, color: const Color(0xFF6B7080)),),
      SizedBox(
        width: 96,
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          textAlign: TextAlign.right,
          keyboardType: const TextInputType.numberWithOptions(decimal: true,signed: true),
          style: AppText.body(context, weight: FontWeight.w700),
          decoration: const InputDecoration(isDense: true,border: InputBorder.none,contentPadding: EdgeInsets.symmetric(vertical: 12)),
        ),
      ),
      if(unit == "%" || unit == "h") Text(unit,style: AppText.body(context, color: const Color(0xFF6B7080)),),
    ],
  );
}
