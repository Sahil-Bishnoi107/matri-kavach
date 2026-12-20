import 'package:matri_kavach/Helpers/ServerClock.dart';

class CaseEvent{
  DateTime time;
  String actor;
  String type;
  String text;
  CaseEvent({required this.time,required this.actor,required this.type,required this.text});

  factory CaseEvent.fromJson(Map<String, dynamic> json){
    return CaseEvent(time: ServerClock.parse(json["time"]),actor: json["actor"],type: json["type"],text: json["text"]);
  }
}