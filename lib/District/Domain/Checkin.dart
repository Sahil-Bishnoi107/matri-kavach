import 'package:matri_kavach/Referral/Domain/Checklists.dart';

class Checkin{
  String facilityId;
  Map<String, bool?> items;
  int nursesOnDuty;
  Map<String, int> bloodUnits;
  DateTime time;
  String by;
  String source;
  Checkin({required this.facilityId,required this.items,required this.nursesOnDuty,required this.bloodUnits,required this.time,required this.by,required this.source});

  factory Checkin.fromSeed(String facilityId,Map<String, dynamic> json,DateTime time,String by){
    List<String> notYes = [];
    for(var v in json["notYes"]){
      notYes.add(v);
    }
    Map<String, bool?> items = {};
    for(ChecklistItem it in Checklists.items){
      items[it.id] = !notYes.contains(it.id);
    }
    Map<String, int> units = {};
    if(json.containsKey("bloodUnits")){
      (json["bloodUnits"] as Map<String, dynamic>).forEach((k, v){ units[k] = v as int; });
    }
    return Checkin(facilityId: facilityId,items: items,nursesOnDuty: json["nursesOnDuty"] ?? 0,bloodUnits: units,time: time,by: by,source: "seed");
  }
}
