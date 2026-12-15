class Ambulance{
  String id;
  String name;
  String driverPhone;
  String emtPhone;
  Ambulance({required this.id,required this.name,required this.driverPhone,required this.emtPhone});

  factory Ambulance.fromJson(Map<String, dynamic> json){
    return Ambulance(id: json["id"],name: json["name"],driverPhone: json["driverPhone"],emtPhone: json["emtPhone"]);
  }
}
