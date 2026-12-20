// Money in paise, rates in basis points (10000 = 100%), so nothing is lost to rounding until it is shown
class RoiInputs{
  final int referrals;        // N, eligible referrals a month
  final int baseRateBp;       // r0, repeat-transfer rate before
  final int newRateBp;        // r1, repeat-transfer rate with the app (can be worse)
  final int journeyCostPaise; // C, cash saved per repeat journey avoided
  final int hoursFreed;       // H, staff hours freed a month (negative if it adds work)
  final int hourValuePaise;   // W, value of one staff hour
  final int feePaise;         // F, monthly fee
  final int otherCostPaise;   // O, the buyer's own monthly running cost
  final int setupPaise;       // S, one-time setup
  final int setupMonths;      // M, months the setup is spread over
  const RoiInputs({required this.referrals,required this.baseRateBp,required this.newRateBp,required this.journeyCostPaise,required this.hoursFreed,required this.hourValuePaise,required this.feePaise,required this.otherCostPaise,required this.setupPaise,required this.setupMonths});
}

class RoiResult{
  final double avoidedJourneys;
  final int cashBenefitPaise;
  final int totalCostPaise;
  final int netCashPaise;
  final int? cashRoiBp;      // null when the cost is zero
  final int staffValuePaise;
  final int netEconomicPaise;
  final int? economicRoiBp;
  final int? breakEvenJourneys; // null when a journey saves no cash
  final double baselineRepeatJourneys;
  const RoiResult({required this.avoidedJourneys,required this.cashBenefitPaise,required this.totalCostPaise,required this.netCashPaise,required this.cashRoiBp,required this.staffValuePaise,required this.netEconomicPaise,required this.economicRoiBp,required this.breakEvenJourneys,required this.baselineRepeatJourneys});
}

class RoiCalculator{
  // null when an input makes no sense: negative counts or costs, rates outside 0-100%, setup spread over no months
  static String? check(RoiInputs i){
    if(i.referrals < 0){return "Referrals can't be negative";}
    if(i.baseRateBp < 0 || i.baseRateBp > 10000 || i.newRateBp < 0 || i.newRateBp > 10000){return "Rates must be between 0% and 100%";}
    if(i.journeyCostPaise < 0 || i.hourValuePaise < 0 || i.feePaise < 0 || i.otherCostPaise < 0 || i.setupPaise < 0){return "Costs can't be negative";}
    if(i.setupMonths <= 0){return "Spread the setup over at least 1 month";}
    return null;
  }

  static RoiResult calculate(RoiInputs i){
    int diffBp = i.baseRateBp - i.newRateBp;
    double avoided = i.referrals * diffBp / 10000;
    int benefit = (i.referrals * diffBp * i.journeyCostPaise / 10000).round();
    int cost = i.feePaise + i.otherCostPaise + (i.setupPaise / i.setupMonths).round();
    int staff = i.hoursFreed * i.hourValuePaise;
    int netCash = benefit - cost;
    int netEconomic = benefit + staff - cost;
    return RoiResult(
      avoidedJourneys: avoided,
      cashBenefitPaise: benefit,
      totalCostPaise: cost,
      netCashPaise: netCash,
      cashRoiBp: cost == 0 ? null : (netCash * 10000 / cost).round(),
      staffValuePaise: staff,
      netEconomicPaise: netEconomic,
      economicRoiBp: cost == 0 ? null : (netEconomic * 10000 / cost).round(),
      breakEvenJourneys: i.journeyCostPaise > 0 ? (cost / i.journeyCostPaise).ceil() : null,
      baselineRepeatJourneys: i.referrals * i.baseRateBp / 10000,
    );
  }

  // the guide's three worked scenarios: 500 referrals, 10% repeat transfers before, ₹1,500 a journey, ₹200 an hour, ₹40,000 a month
  static RoiInputs scenario(String name){
    int r1 = name == "downside" ? 800 : (name == "upside" ? 300 : 500);
    int h = name == "downside" ? 30 : (name == "upside" ? 90 : 75);
    return RoiInputs(referrals: 500,baseRateBp: 1000,newRateBp: r1,journeyCostPaise: 150000,hoursFreed: h,hourValuePaise: 20000,feePaise: 4000000,otherCostPaise: 0,setupPaise: 0,setupMonths: 1);
  }

  // ₹ with Indian grouping (₹1,23,456), whole rupees, a real minus sign for losses
  static String rupees(int paise){
    int r = (paise.abs() / 100).round();
    String s = r.toString();
    if(s.length > 3){
      String last = s.substring(s.length - 3);
      String rest = s.substring(0, s.length - 3);
      List<String> parts = [];
      while(rest.length > 2){
        parts.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if(rest.isNotEmpty){parts.insert(0, rest);}
      s = "${parts.join(",")},$last";
    }
    return "${paise < 0 ? "\u2212" : ""}\u20B9$s";
  }

  static String percent(int? bp){
    if(bp == null){return "\u2013";}
    String v = (bp.abs() / 100).toStringAsFixed(2);
    return "${bp < 0 ? "\u2212" : (bp > 0 ? "+" : "")}$v%";
  }
}