class Patient{
  String name;
  int? age;
  String? bloodGroup;
  String familyPhone;
  bool? familyTold;
  Patient({required this.name,required this.age,required this.bloodGroup,required this.familyPhone,required this.familyTold});

  factory Patient.fromJson(Map<String, dynamic> json){
    return Patient(name: json["name"],age: json["age"],bloodGroup: json["bloodGroup"],familyPhone: json["familyPhone"],familyTold: json["familyTold"]);
  }

  Map<String, dynamic> toJson(){
    return {"name": name,"age": age,"bloodGroup": bloodGroup,"familyPhone": familyPhone,"familyTold": familyTold};
  }
}
