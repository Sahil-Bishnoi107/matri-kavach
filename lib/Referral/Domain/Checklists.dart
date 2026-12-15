class ChecklistItem{
  String id;
  String group;
  String label;
  String short;
  ChecklistItem({required this.id,required this.group,required this.label,required this.short});
}

class Emergency{
  String id;
  String label;
  String hindi;
  String svg;
  int color;
  List<String> requires;
  bool needsBlood;
  bool routed;
  String? safetyNote;
  Emergency({required this.id,required this.label,required this.hindi,required this.svg,required this.color,required this.requires,required this.needsBlood,required this.routed,this.safetyNote});
}

class Checklists{
  static const String signedBy = "Readiness checklists signed by M Gufran, clinical lead";
  static const List<String> groups = ["Staff", "Rooms and beds", "Blood and drugs", "Equipment and lab"];
  static const List<String> bloodGroups = ["A+", "A-", "B+", "B-", "O+", "O-", "AB+", "AB-"];

  static List<ChecklistItem> items = [
    ChecklistItem(id: "obstetrician",group: "Staff",label: "Obstetrician on duty, or on call within 15 min",short: "obstetrician"),
    ChecklistItem(id: "anaesthetist",group: "Staff",label: "Anaesthetist on duty",short: "anaesthetist"),
    ChecklistItem(id: "paed",group: "Staff",label: "Paediatrician on duty or on call",short: "paediatrician"),
    ChecklistItem(id: "theatre",group: "Rooms and beds",label: "Operating theatre free, suction working",short: "free theatre"),
    ChecklistItem(id: "bed",group: "Rooms and beds",label: "Post-op or HDU bed free",short: "post-op bed"),
    ChecklistItem(id: "hdu",group: "Rooms and beds",label: "HDU or ICU bed free",short: "HDU bed"),
    ChecklistItem(id: "sncu",group: "Rooms and beds",label: "SNCU (newborn unit) bed free",short: "SNCU bed"),
    ChecklistItem(id: "blood",group: "Blood and drugs",label: "Blood of her group, or cross-match within 1 hour",short: "blood"),
    ChecklistItem(id: "uterotonics",group: "Blood and drugs",label: "Oxytocin, misoprostol, tranexamic acid in stock",short: "uterotonics"),
    ChecklistItem(id: "iv",group: "Blood and drugs",label: "IV fluids and cannulas in stock",short: "IV fluids"),
    ChecklistItem(id: "mgso4",group: "Blood and drugs",label: "Magnesium sulphate + calcium gluconate in stock",short: "magnesium sulphate"),
    ChecklistItem(id: "antihtn",group: "Blood and drugs",label: "Labetalol or nifedipine in stock",short: "BP drugs"),
    ChecklistItem(id: "antibiotics",group: "Blood and drugs",label: "IV antibiotics in stock",short: "IV antibiotics"),
    ChecklistItem(id: "airway",group: "Equipment and lab",label: "Oxygen, suction, bag-mask, BP and SpO2 monitor working",short: "oxygen and monitor"),
    ChecklistItem(id: "lab",group: "Equipment and lab",label: "Emergency lab open: blood counts, kidney, liver",short: "emergency lab"),
    ChecklistItem(id: "usg",group: "Equipment and lab",label: "Ultrasound available",short: "ultrasound"),
    ChecklistItem(id: "newborn",group: "Equipment and lab",label: "Newborn resuscitation corner ready",short: "newborn corner"),
  ];

  static List<Emergency> emergencies = [
    Emergency(id: "pph",label: "Heavy bleeding after delivery",hindi: "प्रसव के बाद भारी रक्तस्राव",svg: "assets/svg/em_pph.svg",color: 0xFFDC2626,
      requires: ["blood", "obstetrician", "anaesthetist", "theatre", "uterotonics", "iv", "bed"],needsBlood: true,routed: true),
    Emergency(id: "eclampsia",label: "Fits or eclampsia",hindi: "दौरे / एक्लेम्पसिया",svg: "assets/svg/em_eclampsia.svg",color: 0xFFDC2626,
      requires: ["mgso4", "antihtn", "obstetrician", "anaesthetist", "airway", "lab", "theatre", "hdu", "newborn"],needsBlood: false,routed: true),
    Emergency(id: "obstructed",label: "Obstructed labour",hindi: "रुका हुआ प्रसव",svg: "assets/svg/em_obstructed.svg",color: 0xFFDC2626,
      requires: ["obstetrician", "anaesthetist", "theatre", "blood", "iv", "antibiotics", "newborn", "bed"],needsBlood: true,routed: true),
    Emergency(id: "aph",label: "Bleeding before delivery",hindi: "प्रसव से पहले रक्तस्राव",svg: "assets/svg/em_aph.svg",color: 0xFFDC2626,
      requires: ["obstetrician", "anaesthetist", "blood", "theatre", "iv", "airway", "usg", "newborn"],needsBlood: true,routed: true,
      safetyNote: "Safety: no vaginal examination until placenta praevia is ruled out by the treating team."),
    Emergency(id: "sepsis",label: "Fever after delivery",hindi: "प्रसव के बाद बुखार",svg: "assets/svg/em_sepsis.svg",color: 0xFFDC2626,
      requires: ["antibiotics", "iv", "airway", "lab", "obstetrician", "anaesthetist", "theatre", "hdu"],needsBlood: false,routed: true),
    Emergency(id: "newborn",label: "Newborn emergency",hindi: "नवजात आपातकाल",svg: "assets/svg/em_newborn.svg",color: 0xFFDC2626,
      requires: ["paed", "sncu", "airway", "newborn"],needsBlood: false,routed: true),
    Emergency(id: "other",label: "Other",hindi: "अन्य",svg: "assets/svg/em_other.svg",color: 0xFF777777,
      requires: [],needsBlood: false,routed: false),
  ];

  static Emergency emergency(String id){
    return emergencies.firstWhere((e) => e.id == id);
  }

  static ChecklistItem item(String id){
    return items.firstWhere((i) => i.id == id);
  }
}
