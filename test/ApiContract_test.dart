import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/Referral/Domain/ReferralCase.dart';

// The JSON files are written by the .NET tests, so these fail if the API and the app drift apart.
void main() {
  Map<String, dynamic> read(String name) => jsonDecode(File("backend/MatriKavach.Api.Tests/contract/$name").readAsStringSync());

  test("the app reads the district the API sends", () {
    DistrictData d = DistrictData.fromApi(read("district.json"));
    expect(d.name, "Devgarh");
    expect(d.facilities.length, 4);
    expect(d.checkins["dh_devgarh"]!.bloodUnits["B+"], 6);
    expect(d.checkins["sdh_kheri"]!.items["anaesthetist"], true);
    expect(d.ambulances.length, 2);
    expect(d.phc.nurse, "Kavitha");
  });

  test("the app reads a sent case with its proposal and timeline", () {
    DistrictData d = DistrictData.fromApi(read("district.json"));
    Map<String, dynamic> json = read("cases.json");
    ReferralCase c = ReferralCase.fromJson(json["cases"][0], d.facilities);
    expect(c.id, "MK-1001");
    expect(c.emergency.id, "pph");
    expect(c.status, "SENT");
    expect(c.primaryId, "dh_devgarh");
    expect(c.backupHeld, true);
    expect(c.backupMinutes, 15);
    expect(c.proposal!.proposed!.facility.id, "dh_devgarh");
    expect(c.proposal!.skipped.first.facility.id, "chc_sonpur");
    expect(c.deadline, isNotNull);
    expect(c.events.any((e) => e.type == "HELD"), true);
  });
}
