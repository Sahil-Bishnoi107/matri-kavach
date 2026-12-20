class GapItem{
  String item;
  String label;
  int expected;
  int known;
  int unavailable;
  int unknown;
  int missing;
  double? rate;
  String flag; // ok | review | insufficient | schedule
  GapItem({required this.item,required this.label,required this.expected,required this.known,required this.unavailable,required this.unknown,required this.missing,required this.rate,required this.flag});

  factory GapItem.fromJson(Map<String, dynamic> json){
    return GapItem(item: json["item"] ?? "",label: json["label"] ?? "",expected: json["expected"] ?? 0,known: json["known"] ?? 0,unavailable: json["unavailable"] ?? 0,unknown: json["unknown"] ?? 0,missing: json["missing"] ?? 0,rate: (json["rate"] as num?)?.toDouble(),flag: json["flag"] ?? "ok");
  }
}

class GapFacility{
  String facilityId;
  String name;
  int expected;
  int updated;
  double? compliance;
  int fullCount;
  int fullMinutes;
  String flag;
  List<GapItem> items;
  GapFacility({required this.facilityId,required this.name,required this.expected,required this.updated,required this.compliance,required this.fullCount,required this.fullMinutes,required this.flag,required this.items});

  factory GapFacility.fromJson(Map<String, dynamic> json){
    List<GapItem> items = [];
    if(json.containsKey("items")){
      for(var v in json["items"]){
        items.add(GapItem.fromJson(v));
      }
    }
    return GapFacility(facilityId: json["facilityId"] ?? "",name: json["name"] ?? "",expected: json["expected"] ?? 0,updated: json["updated"] ?? 0,compliance: (json["compliance"] as num?)?.toDouble(),fullCount: json["fullCount"] ?? 0,fullMinutes: json["fullMinutes"] ?? 0,flag: json["flag"] ?? "ok",items: items);
  }

  List<GapItem> get flagged => items.where((i) => i.flag == "review").toList();
}

// shortage and silence kept apart: unavailable counts only answers that said no
class ResourceGaps{
  String source;
  DateTime from;
  DateTime to;
  DateTime asOf;
  DateTime? trackingStarts;
  List<GapFacility> facilities;
  ResourceGaps({required this.source,required this.from,required this.to,required this.asOf,required this.trackingStarts,required this.facilities});

  factory ResourceGaps.fromJson(Map<String, dynamic> json){
    List<GapFacility> facilities = [];
    if(json.containsKey("facilities")){
      for(var v in json["facilities"]){
        facilities.add(GapFacility.fromJson(v));
      }
    }
    return ResourceGaps(source: json["source"] ?? "",from: DateTime.parse(json["from"]),to: DateTime.parse(json["to"]),asOf: DateTime.parse(json["asOf"]),trackingStarts: json["trackingStarts"] == null ? null : DateTime.parse(json["trackingStarts"]),facilities: facilities);
  }
}