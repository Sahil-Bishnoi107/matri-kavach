class CallParty {
  String key;
  String name;
  bool online;

  CallParty({required this.key,required this.name,required this.online});

  factory CallParty.fromJson(Map<String, dynamic> json){
    return CallParty(key: json["key"], name: json["name"], online: json["online"]);
  }
}
