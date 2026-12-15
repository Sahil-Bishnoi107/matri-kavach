import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/Referral/Domain/Checklists.dart';
import 'package:matri_kavach/Referral/Domain/RoutingEngine.dart';

void main() {
  DateTime seed = DateTime(2026, 12, 15, 20, 5);
  DateTime now = DateTime(2026, 12, 15, 22, 45);

  DistrictData load(){
    return DistrictData.fromJson(jsonDecode(File("assets/data/district.json").readAsStringSync()), seed);
  }

  Proposal run(DistrictData d,String em,String? bg,{Set<String>? tried}){
    return RoutingEngine.propose(d.facilities, d.checkins, d.fullAt, Checklists.emergency(em), bg, tried ?? {}, now);
  }

  test("eta formula", () {
    expect(RoutingEngine.eta(9), 25);
    expect(RoutingEngine.eta(21), 59);
    expect(RoutingEngine.eta(25), 70);
    expect(RoutingEngine.eta(52), 146);
  });

  test("PPH B+ -> DH, backup SDH, CHC skipped for anaesthetist and B+", () {
    Proposal p = run(load(), "pph", "B+");
    expect(p.proposed!.facility.id, "dh_devgarh");
    expect(p.proposed!.eta, 59);
    expect(p.backup!.facility.id, "sdh_kheri");
    expect(p.backup!.eta, 70);
    FacilityStatus chc = p.skipped.firstWhere((s) => s.facility.id == "chc_sonpur");
    expect(chc.missing, containsAll(["anaesthetist", "blood_stock"]));
    expect(chc.reason("B+"), contains("no anaesthetist"));
  });

  test("PPH B- -> SDH, no backup", () {
    Proposal p = run(load(), "pph", "B-");
    expect(p.proposed!.facility.id, "sdh_kheri");
    expect(p.backup, isNull);
  });

  test("Eclampsia -> SDH (DH has no HDU bed)", () {
    Proposal p = run(load(), "eclampsia", null);
    expect(p.proposed!.facility.id, "sdh_kheri");
    expect(p.backup, isNull);
    expect(p.skipped.firstWhere((s) => s.facility.id == "dh_devgarh").missing, ["hdu"]);
  });

  test("Sepsis -> SDH", () {
    Proposal p = run(load(), "sepsis", null);
    expect(p.proposed!.facility.id, "sdh_kheri");
    expect(p.backup, isNull);
  });

  test("Newborn -> DH, backup SDH", () {
    Proposal p = run(load(), "newborn", null);
    expect(p.proposed!.facility.id, "dh_devgarh");
    expect(p.backup!.facility.id, "sdh_kheri");
  });

  test("Obstructed labour and APH B+ -> DH, backup SDH", () {
    for(String em in ["obstructed", "aph"]){
      Proposal p = run(load(), em, "B+");
      expect(p.proposed!.facility.id, "dh_devgarh");
      expect(p.backup!.facility.id, "sdh_kheri");
    }
  });

  test("DH says 3 -> SDH next; then nobody ready -> GMC fallback", () {
    DistrictData d = load();
    expect(RoutingEngine.next(d.facilities, d.checkins, d.fullAt, Checklists.emergency("pph"), "B+", {"dh_devgarh"}, now)!.facility.id, "sdh_kheri");
    Proposal p = run(d, "pph", "B+", tried: {"dh_devgarh", "sdh_kheri"});
    expect(p.proposed, isNull);
    expect(p.fallback!.facility.id, "gmc_rajnagar");
  });

  test("SDH with no check-in this shift is UNCERTAIN, never proposed", () {
    DistrictData d = load();
    d.checkins.remove("sdh_kheri");
    Proposal p = run(d, "eclampsia", null);
    expect(p.proposed, isNull);
    expect(p.skipped.firstWhere((s) => s.facility.id == "sdh_kheri").status, RoutingEngine.uncertain);
  });

  test("old check-in (8 h+) counts as uncertain", () {
    DistrictData d = load();
    d.checkins["dh_devgarh"]!.time = now.subtract(const Duration(hours: 9));
    Proposal p = run(d, "pph", "B+");
    expect(p.proposed!.facility.id, "sdh_kheri");
  });

  test("FULL in the last 2 hours is skipped", () {
    DistrictData d = load();
    d.fullAt["dh_devgarh"] = now.subtract(const Duration(minutes: 30));
    expect(run(d, "pph", "B+").proposed!.facility.id, "sdh_kheri");
  });

  test("same input 100 times gives the same output", () {
    DistrictData d = load();
    Proposal first = run(d, "pph", "B+");
    for(int i = 0; i < 100; i++){
      Proposal p = run(d, "pph", "B+");
      expect(p.proposed!.facility.id, first.proposed!.facility.id);
      expect(p.backup!.facility.id, first.backup!.facility.id);
    }
  });

  test("Other is never routed", () {
    Proposal p = run(load(), "other", "B+");
    expect(p.routed, false);
    expect(p.proposed, isNull);
  });
}
