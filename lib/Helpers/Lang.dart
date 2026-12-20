import 'dart:convert';

import 'package:flutter/services.dart';

// Hindi for the app's own texts, keyed by the English text (assets/lang/hi.json).
// Names that come from the backend (hospitals, mothers, nurses) are never translated.
class Lang {
  static String code = "en";
  static Map<String, String> hi = {};

  static Future<void> load()async{
    try{
      String raw = await rootBundle.loadString("assets/lang/hi.json");
      Map<String, dynamic> m = json.decode(raw);
      for(var e in m.entries){
        hi[e.key] = e.value.toString();
      }
    }
    catch(e){
      print("Exception occured while loading hindi texts : $e");
    }
  }
}

String tr(String en){
  if(Lang.code != "hi"){return en;}
  return Lang.hi[en] ?? en;
}

// tr for texts with values in them, keys like "{0} km away"
String trf(String en,List<Object?> args){
  String s = tr(en);
  for(int i = 0; i < args.length; i++){
    s = s.replaceAll("{$i}", "${args[i]}");
  }
  return s;
}

// checklist short names are lower case in English; capitalised for a row label
String trCap(String en){
  if(Lang.code == "hi" && Lang.hi.containsKey(en)){return Lang.hi[en]!;}
  return en.isEmpty ? en : en[0].toUpperCase() + en.substring(1);
}
