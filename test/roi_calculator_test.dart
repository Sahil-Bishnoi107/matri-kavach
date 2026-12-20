import 'package:flutter_test/flutter_test.dart';
import 'package:matri_kavach/Insights/Domain/RoiCalculator.dart';

void main(){
  test("the guide's three scenarios", (){
    RoiResult down = RoiCalculator.calculate(RoiCalculator.scenario("downside"));
    expect(down.netCashPaise, -2500000);
    expect(down.cashRoiBp, -6250);
    expect(down.economicRoiBp, -4750);
    RoiResult base = RoiCalculator.calculate(RoiCalculator.scenario("base"));
    expect(base.avoidedJourneys, 25);
    expect(base.cashBenefitPaise, 3750000);
    expect(base.netCashPaise, -250000);
    expect(base.cashRoiBp, -625);
    expect(base.staffValuePaise, 1500000);
    expect(base.netEconomicPaise, 1250000);
    expect(base.economicRoiBp, 3125);
    expect(base.breakEvenJourneys, 27);
    RoiResult up = RoiCalculator.calculate(RoiCalculator.scenario("upside"));
    expect(up.netCashPaise, 1250000);
    expect(up.cashRoiBp, 3125);
    expect(up.economicRoiBp, 7625);
  });

  test("a trip that saves no cash", (){
    RoiInputs b = RoiCalculator.scenario("base");
    RoiResult r = RoiCalculator.calculate(RoiInputs(referrals: b.referrals,baseRateBp: b.baseRateBp,newRateBp: b.newRateBp,journeyCostPaise: 0,hoursFreed: b.hoursFreed,hourValuePaise: b.hourValuePaise,feePaise: b.feePaise,otherCostPaise: 0,setupPaise: 0,setupMonths: 1));
    expect(r.cashRoiBp, -10000);
    expect(r.economicRoiBp, -6250);
    expect(r.breakEvenJourneys, null);
  });

  test("zero cost hides percentages, setup is spread over months", (){
    RoiResult r = RoiCalculator.calculate(const RoiInputs(referrals: 10,baseRateBp: 1000,newRateBp: 500,journeyCostPaise: 100,hoursFreed: 0,hourValuePaise: 0,feePaise: 0,otherCostPaise: 0,setupPaise: 0,setupMonths: 1));
    expect(r.cashRoiBp, null);
    RoiResult s = RoiCalculator.calculate(const RoiInputs(referrals: 0,baseRateBp: 0,newRateBp: 0,journeyCostPaise: 0,hoursFreed: 0,hourValuePaise: 0,feePaise: 0,otherCostPaise: 0,setupPaise: 1200000,setupMonths: 12));
    expect(s.totalCostPaise, 100000);
  });

  test("bad inputs are refused, a worse rate is allowed", (){
    RoiInputs b = RoiCalculator.scenario("base");
    expect(RoiCalculator.check(b), null);
    expect(RoiCalculator.check(RoiInputs(referrals: 500,baseRateBp: 1000,newRateBp: 12000,journeyCostPaise: 1,hoursFreed: 0,hourValuePaise: 0,feePaise: 1,otherCostPaise: 0,setupPaise: 0,setupMonths: 1)) != null, true);
    expect(RoiCalculator.check(RoiInputs(referrals: 500,baseRateBp: 1000,newRateBp: 500,journeyCostPaise: -1,hoursFreed: 0,hourValuePaise: 0,feePaise: 1,otherCostPaise: 0,setupPaise: 0,setupMonths: 1)) != null, true);
    expect(RoiCalculator.check(RoiInputs(referrals: 500,baseRateBp: 1000,newRateBp: 500,journeyCostPaise: 1,hoursFreed: 0,hourValuePaise: 0,feePaise: 1,otherCostPaise: 0,setupPaise: 0,setupMonths: 0)) != null, true);
    RoiResult worse = RoiCalculator.calculate(RoiInputs(referrals: 500,baseRateBp: 500,newRateBp: 1000,journeyCostPaise: 150000,hoursFreed: -10,hourValuePaise: 20000,feePaise: 4000000,otherCostPaise: 0,setupPaise: 0,setupMonths: 1));
    expect(worse.avoidedJourneys, -25);
    expect(worse.netCashPaise < 0, true);
  });

  test("Indian rupee grouping and signs", (){
    expect(RoiCalculator.rupees(4000000), "\u20B940,000");
    expect(RoiCalculator.rupees(12345678900), "\u20B912,34,56,789");
    expect(RoiCalculator.rupees(-250000), "\u2212\u20B92,500");
    expect(RoiCalculator.percent(-625), "\u22126.25%");
    expect(RoiCalculator.percent(3125), "+31.25%");
    expect(RoiCalculator.percent(null), "\u2013");
  });
}