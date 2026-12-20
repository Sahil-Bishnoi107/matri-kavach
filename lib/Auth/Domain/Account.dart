class Account{
  String phone;
  String name;
  String role;
  String? facilityId;
  String party;
  Account({required this.phone,required this.name,required this.role,required this.facilityId,required this.party});

  bool get isNurse => role == "nurse";
  bool get isLabour => role == "labour";
  bool get isAmbulance => role == "ambulance";
  bool get isDistrict => role == "district";
  // a role this app has no screen for is never treated as a nurse
  bool get isKnown => isNurse || isLabour || isAmbulance || isDistrict;

  factory Account.fromJson(Map<String, dynamic> json){
    return Account(
      phone: json["phone"] ?? "",
      name: json["name"] ?? "",
      role: json["role"] ?? "",
      facilityId: json["facilityId"],
      party: json["party"] ?? "",
    );
  }

  Map<String, dynamic> toJson(){
    return {"phone": phone,"name": name,"role": role,"facilityId": facilityId,"party": party};
  }
}