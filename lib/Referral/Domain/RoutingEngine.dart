import 'package:matri_kavach/District/Domain/Checkin.dart';
import 'package:matri_kavach/District/Domain/Facility.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Referral/Domain/Checklists.dart';

class FacilityStatus{
  Facility facility;
  String status;
  List<String> missing;
  int eta;
  Checkin? checkin;
  FacilityStatus({required this.facility,required this.status,required this.missing,required this.eta,required this.checkin});

  bool get isReady => status == RoutingEngine.ready;

  factory FacilityStatus.fromJson(Map<String, dynamic> json,List<Facility> facilities){
    List<String> missing = [];
    for(var v in json["missing"]){
      missing.add(v);
    }
    return FacilityStatus(facility: facilities.firstWhere((f) => f.id == json["facilityId"]),status: json["status"],missing: missing,eta: json["eta"],checkin: json["checkin"] == null ? null : Checkin.fromApi(json["checkin"]));
  }

  String reason(String? bloodGroup){
    if(status == RoutingEngine.full){return tr("pressed FULL");}
    if(status == RoutingEngine.uncertain){return tr("no check-in this shift");}
    List<String> parts = [];
    for(String m in missing){
      if(m == "blood_stock"){
        parts.add(trf("no {0} blood", [bloodGroup ?? ""]).replaceAll("  ", " "));
      }
      else{
        parts.add(trf("no {0}", [tr(Checklists.item(m).short)]));
      }
    }
    return trf("{0} tonight", [parts.join(", ")]);
  }
}

class Proposal{
  bool routed;
  FacilityStatus? proposed;
  FacilityStatus? backup;
  List<FacilityStatus> skipped;
  FacilityStatus? fallback;
  Proposal({required this.routed,required this.proposed,required this.backup,required this.skipped,required this.fallback});

  factory Proposal.fromJson(Map<String, dynamic> json,List<Facility> facilities){
    List<FacilityStatus> skipped = [];
    for(var v in json["skipped"]){
      skipped.add(FacilityStatus.fromJson(v, facilities));
    }
    return Proposal(
      routed: json["routed"],
      proposed: json["proposed"] == null ? null : FacilityStatus.fromJson(json["proposed"], facilities),
      backup: json["backup"] == null ? null : FacilityStatus.fromJson(json["backup"], facilities),
      skipped: skipped,
      fallback: json["fallback"] == null ? null : FacilityStatus.fromJson(json["fallback"], facilities),
    );
  }
}

// Pure rules: no clock reads, no randomness, no AI. "now" is always passed in.
class RoutingEngine{
  static const String ready = "READY";
  static const String notReady = "NOT_READY";
  static const String uncertain = "UNCERTAIN";
  static const String full = "FULL";
  static const Duration shiftLength = Duration(hours: 8);
  static const Duration fullLength = Duration(hours: 2);

  static int eta(double km){
    return (km / 30 * 60 * 1.4).round();
  }

  static FacilityStatus status(Facility f,Checkin? c,DateTime? fullAt,Emergency e,String? bloodGroup,DateTime now){
    int minutes = eta(f.km);
    if(fullAt != null && now.difference(fullAt) < fullLength){
      return FacilityStatus(facility: f,status: full,missing: [],eta: minutes,checkin: c);
    }
    if(c == null || now.difference(c.time) >= shiftLength){
      return FacilityStatus(facility: f,status: uncertain,missing: [],eta: minutes,checkin: c);
    }
    List<String> missing = [];
    for(String id in e.requires){
      if(c.items[id] != true){missing.add(id);}
    }
    // units not given for her group count as none: the hospital must say it has her blood
    if(e.needsBlood && bloodGroup != null && (c.bloodUnits[bloodGroup] ?? 0) == 0 && !missing.contains("blood")){
      missing.add("blood_stock");
    }
    return FacilityStatus(facility: f,status: missing.isEmpty ? ready : notReady,missing: missing,eta: minutes,checkin: c);
  }

  static List<FacilityStatus> statuses(List<Facility> facilities,Map<String, Checkin> checkins,Map<String, DateTime> fullAt,Emergency e,String? bloodGroup,DateTime now){
    List<FacilityStatus> list = [];
    for(Facility f in facilities){
      if(!f.isHospital){continue;}
      list.add(status(f, checkins[f.id], fullAt[f.id], e, bloodGroup, now));
    }
    list.sort(_byEta);
    return list;
  }

  static List<FacilityStatus> candidates(List<Facility> facilities,Map<String, Checkin> checkins,Map<String, DateTime> fullAt,Emergency e,String? bloodGroup,Set<String> tried,DateTime now){
    List<FacilityStatus> list = [];
    for(FacilityStatus s in statuses(facilities, checkins, fullAt, e, bloodGroup, now)){
      if(s.isReady && !tried.contains(s.facility.id)){list.add(s);}
    }
    return list;
  }

  static Proposal propose(List<Facility> facilities,Map<String, Checkin> checkins,Map<String, DateTime> fullAt,Emergency e,String? bloodGroup,Set<String> tried,DateTime now){
    if(!e.routed){
      return Proposal(routed: false,proposed: null,backup: null,skipped: [],fallback: null);
    }
    List<FacilityStatus> all = statuses(facilities, checkins, fullAt, e, bloodGroup, now);
    List<FacilityStatus> cands = candidates(facilities, checkins, fullAt, e, bloodGroup, tried, now);
    List<FacilityStatus> skipped = [];
    for(FacilityStatus s in all){
      if(!s.isReady){skipped.add(s);}
    }
    FacilityStatus? fb;
    if(cands.isEmpty){fb = fallback(facilities, checkins, fullAt, e, bloodGroup, now);}
    return Proposal(
      routed: true,
      proposed: cands.isNotEmpty ? cands[0] : null,
      backup: cands.length > 1 ? cands[1] : null,
      skipped: skipped,
      fallback: fb,
    );
  }

  static FacilityStatus? next(List<Facility> facilities,Map<String, Checkin> checkins,Map<String, DateTime> fullAt,Emergency e,String? bloodGroup,Set<String> tried,DateTime now){
    List<FacilityStatus> cands = candidates(facilities, checkins, fullAt, e, bloodGroup, tried, now);
    return cands.isEmpty ? null : cands[0];
  }

  static FacilityStatus? fallback(List<Facility> facilities,Map<String, Checkin> checkins,Map<String, DateTime> fullAt,Emergency e,String? bloodGroup,DateTime now){
    for(Facility f in facilities){
      if(f.kind == "fallback"){return status(f, checkins[f.id], fullAt[f.id], e, bloodGroup, now);}
    }
    return null;
  }

  static int readyCount(List<Facility> facilities,Map<String, Checkin> checkins,Map<String, DateTime> fullAt,DateTime now){
    int n = 0;
    for(Facility f in facilities){
      if(!f.isHospital){continue;}
      Checkin? c = checkins[f.id];
      bool isFull = fullAt[f.id] != null && now.difference(fullAt[f.id]!) < fullLength;
      if(c != null && now.difference(c.time) < shiftLength && !isFull){n++;}
    }
    return n;
  }

  static int _byEta(FacilityStatus a,FacilityStatus b){
    int c = a.eta.compareTo(b.eta);
    if(c != 0){return c;}
    return a.facility.km.compareTo(b.facility.km);
  }
}
