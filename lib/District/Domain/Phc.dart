class Phc{
  String id;
  String name;
  double lat;
  double lng;
  String nurse;
  String phone;
  Phc({required this.id,required this.name,required this.lat,required this.lng,required this.nurse,required this.phone});

  factory Phc.fromJson(Map<String, dynamic> json){
    return Phc(
      id: json["id"],
      name: json["name"],
      lat: (json["lat"] as num).toDouble(),
      lng: (json["lng"] as num).toDouble(),
      nurse: json["nurse"],
      phone: json["phone"],
    );
  }
}
