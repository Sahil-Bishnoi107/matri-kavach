class Facility{
  String id;
  String name;
  String shortName;
  String kind;
  double km;
  double lat;
  double lng;
  String inCharge;
  String phone;
  Facility({required this.id,required this.name,required this.shortName,required this.kind,required this.km,required this.lat,required this.lng,required this.inCharge,required this.phone});

  bool get isHospital => kind == "hospital";

  factory Facility.fromJson(Map<String, dynamic> json){
    return Facility(
      id: json["id"],
      name: json["name"],
      shortName: json["shortName"],
      kind: json["kind"],
      km: (json["km"] as num).toDouble(),
      lat: (json["lat"] as num).toDouble(),
      lng: (json["lng"] as num).toDouble(),
      inCharge: json["inCharge"],
      phone: json["phone"],
    );
  }
}
