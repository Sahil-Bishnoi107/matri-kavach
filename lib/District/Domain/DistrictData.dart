import 'package:matri_kavach/District/Domain/Ambulance.dart';
import 'package:matri_kavach/District/Domain/Checkin.dart';
import 'package:matri_kavach/District/Domain/Facility.dart';
import 'package:matri_kavach/District/Domain/Patient.dart';
import 'package:matri_kavach/District/Domain/Phc.dart';
import 'package:matri_kavach/Helpers/ServerClock.dart';

class DistrictData{
  String name;
  Phc phc;
  Patient mother;
  List<Facility> facilities;
  List<Ambulance> ambulances;
  Map<String, Checkin> checkins;
  Map<String, DateTime> fullAt;
  String? alwaysReady;
  DistrictData({required this.name,required this.phc,required this.mother,required this.facilities,required this.ambulances,required this.checkins,required this.fullAt,this.alwaysReady});

  factory DistrictData.fromJson(Map<String, dynamic> json,DateTime seedTime){
    List<Facility> facilities = [];
    Map<String, Checkin> checkins = {};
    for(var v in json["facilities"]){
      Facility f = Facility.fromJson(v);
      facilities.add(f);
      if(v.containsKey("checkin")){
        checkins[f.id] = Checkin.fromSeed(f.id, v["checkin"], seedTime, f.inCharge);
      }
    }
    List<Ambulance> ambulances = [];
    for(var v in json["ambulances"]){
      ambulances.add(Ambulance.fromJson(v));
    }
    return DistrictData(
      name: json["district"],
      phc: Phc.fromJson(json["phc"]),
      mother: Patient.fromJson(json["mother"]),
      facilities: facilities,
      ambulances: ambulances,
      checkins: checkins,
      fullAt: {},
    );
  }

  Facility facility(String id){
    return facilities.firstWhere((f) => f.id == id);
  }

  factory DistrictData.fromApi(Map<String, dynamic> json){
    ServerClock.sync(json["serverNow"]);
    List<Facility> facilities = [];
    for(var v in json["facilities"]){
      facilities.add(Facility.fromJson(v));
    }
    List<Ambulance> ambulances = [];
    for(var v in json["ambulances"]){
      ambulances.add(Ambulance.fromJson(v));
    }
    Map<String, Checkin> checkins = {};
    for(var v in json["checkins"]){
      Checkin c = Checkin.fromApi(v);
      checkins[c.facilityId] = c;
    }
    Map<String, DateTime> fullAt = {};
    (json["fullAt"] as Map<String, dynamic>).forEach((k, v){ fullAt[k] = ServerClock.parse(v); });
    return DistrictData(name: json["name"],phc: Phc.fromJson(json["phc"]),mother: Patient.fromJson(json["mother"]),facilities: facilities,ambulances: ambulances,checkins: checkins,fullAt: fullAt,alwaysReady: json["alwaysReady"]);
  }
}
