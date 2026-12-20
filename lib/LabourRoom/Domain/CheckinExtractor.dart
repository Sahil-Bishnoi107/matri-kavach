import 'package:matri_kavach/Referral/Domain/Checklists.dart';

class CheckinDraft{
  Map<String, bool?> items;
  int? nursesOnDuty;
  Map<String, int> bloodUnits;
  // items the speaker said are not known: these clear an old answer instead of leaving it
  Set<String> unknown;
  CheckinDraft({required this.items,required this.nursesOnDuty,required this.bloodUnits,required this.unknown});
}

// Layer A rule parser: synonyms + negation per clause. The on-device LLM replaces it in Round 2 and falls back to it.
// Hindi speech comes back in Devanagari, often mixed with English letters, so every item has both forms.
class CheckinExtractor{
  static const Map<String, List<String>> synonyms = {
    "obstetrician": ["obstetrician", "gynaecologist", "gynecologist", "gynae doctor", "gyne doctor", "gynae", "gyne", "obg", "ob gyn", "lady doctor", "गायनी डॉक्टर", "गाइनी डॉक्टर", "गायनेकोलॉजिस्ट", "स्त्री रोग विशेषज्ञ", "प्रसूति विशेषज्ञ", "लेडी डॉक्टर", "गायनी", "गाइनी", "ओबीजी", "स्त्री रोग"],
    "anaesthetist": ["anaesthetist", "anesthetist", "anaesthesia doctor", "anesthesia doctor", "anaesthesia", "anesthesia", "behoshi wale doctor", "behoshi", "बेहोशी वाले डॉक्टर", "बेहोशी के डॉक्टर", "एनेस्थीसिया डॉक्टर", "एनेस्थेटिस्ट", "एनेस्थीसिया", "एनेस्थेसिया", "बेहोशी"],
    "paed": ["paediatrician", "pediatrician", "child doctor", "bachcho ke doctor", "bacchon ke doctor", "paed", "peds", "बच्चों के डॉक्टर", "बच्चे के डॉक्टर", "शिशु रोग विशेषज्ञ", "पीडियाट्रिशियन", "बाल रोग", "शिशु रोग"],
    "theatre": ["operation theatre", "operating theatre", "operation theater", "theatre", "theater", "ot", "ऑपरेशन थिएटर", "ऑपरेशन थियेटर", "थिएटर", "थियेटर", "ओटी"],
    "hdu": ["hdu bed", "icu bed", "hdu", "icu", "एचडीयू बेड", "आईसीयू बेड", "एचडीयू", "आईसीयू"],
    "sncu": ["sncu bed", "sncu", "newborn unit", "एसएनसीयू बेड", "एसएनसीयू", "नवजात यूनिट"],
    "bed": ["post-op bed", "post op bed", "postop bed", "bed", "पोस्ट ऑप बेड", "बेड", "बिस्तर"],
    "blood": ["cross match", "cross-match", "crossmatch", "blood", "khoon", "क्रॉस मैच", "क्रॉसमैच", "खून", "ब्लड", "रक्त"],
    "uterotonics": ["uterotonics", "oxytocin", "misoprostol", "tranexamic acid", "tranexamic", "txa", "ऑक्सीटोसिन", "मिसोप्रोस्टोल", "ट्रानेक्सामिक"],
    "iv": ["iv fluids", "iv fluid", "fluids", "cannulas", "cannula", "drip", "आईवी फ्लूइड", "आईवी", "ड्रिप", "ग्लूकोज़", "ग्लूकोज", "कैनुला", "फ्लूइड"],
    "mgso4": ["magnesium sulphate", "magnesium sulfate", "mag sulph", "magsulf", "mgso4", "magnesium", "मैग्नीशियम सल्फेट", "मैग्नीशियम", "मैगसल्फ"],
    "antihtn": ["labetalol", "nifedipine", "bp medicine", "bp ki dawa", "bp drugs", "बीपी की दवाई", "बीपी की दवा", "लेबेटालोल", "निफेडिपाइन", "निफेडिपिन"],
    "antibiotics": ["antibiotics", "antibiotic", "एंटीबायोटिक्स", "एंटीबायोटिक"],
    "airway": ["oxygen", "suction", "bag mask", "ambu bag", "monitor", "ऑक्सीजन", "सक्शन", "मॉनिटर", "अंबू बैग", "बैग मास्क"],
    "lab": ["laboratory", "lab", "लेबोरेटरी", "प्रयोगशाला", "लैब", "जांच", "जाँच"],
    "usg": ["ultrasound", "sonography", "usg", "अल्ट्रासाउंड", "सोनोग्राफी", "यूएसजी"],
    "newborn": ["newborn resuscitation corner", "newborn resuscitation", "resuscitation corner", "newborn corner", "baby corner", "nbcc", "न्यूबॉर्न कॉर्नर", "न्यू बॉर्न कॉर्नर", "नवजात कॉर्नर", "नवजात"],
  };

  // "not said" wins over everything: the hospital does not know yet, so the item stays blank instead of a guess
  static const List<String> unknowns = ["unknown", "not sure", "not checked", "pata nahi", "nahi pata", "malum nahi", "maloom nahi", "check nahi kiya", "check nahi", "confirm nahi",
    "पता नहीं", "नहीं पता", "मालूम नहीं", "चेक नहीं किया", "चेक नहीं", "कन्फर्म नहीं"];

  // "no" also covers busy right now and only later ("kal aayenge" is not tonight).
  // "खाली" (empty) is left out on purpose: "bed खाली है" means the bed is free
  static const List<String> negations = ["nahi", "nahin", "nai", "not", "no", "khatam", "busy", "leave", "kharab", "unavailable", "absent", "out of stock", "band",
    "occupied", "in use", "engaged", "full", "operation mein", "operation me", "kal", "tomorrow", "later", "baad mein", "baad me", "aayenge", "aaenge", "coming",
    "नहीं", "नही", "नहि", "ना", "नो", "नॉट", "खत्म", "ख़त्म", "खतम", "खराब", "ख़राब", "बंद", "छुट्टी", "व्यस्त", "बिजी", "बिज़ी", "लीव",
    "भरा", "फुल", "ऑपरेशन में", "कल", "बाद में", "आएंगे", "आएँगे", "आयेंगे"];

  static const Map<String, int> numberWords = {
    "ek": 1, "do": 2, "teen": 3, "char": 4, "chaar": 4, "paanch": 5, "panch": 5, "chhe": 6, "chhah": 6, "saat": 7, "aath": 8, "nau": 9, "das": 10,
    "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10,
    "एक": 1, "दो": 2, "तीन": 3, "चार": 4, "पांच": 5, "पाँच": 5, "छह": 6, "छः": 6, "छे": 6, "सात": 7, "आठ": 8, "नौ": 9, "दस": 10,
    "zero": 0, "shunya": 0, "none": 0, "शून्य": 0, "ज़ीरो": 0, "जीरो": 0,
  };

  static const Map<String, String> devanagariGroups = {"एबी": "AB", "ए": "A", "बी": "B", "ओ": "O"};

  static CheckinDraft extract(String transcript){
    Map<String, bool?> items = {};
    for(ChecklistItem it in Checklists.items){
      items[it.id] = null;
    }
    int? nurses;
    Map<String, int> units = {};

    List<String> pairs = [];
    synonyms.forEach((id, words){
      for(String w in words){
        pairs.add("$id|$w");
      }
    });
    pairs.sort((a, b) => b.split("|")[1].length.compareTo(a.split("|")[1].length));

    List<String> queue = _clauses(_digits(transcript.toLowerCase()));
    List<String> lastFound = [];
    Set<String> unknown = {};
    // the theatre item means a free OT with working suction, so suction is followed on its own: "yes", "no" or "unknown"
    String suction = "";
    bool lastSuction = false;
    while(queue.isNotEmpty){
      String clause = queue.removeAt(0);
      String? g = _bloodGroup(clause);
      if(g != null){
        // "बी पॉजिटिव तीन यूनिट दो नर्स": the blood part ends at the unit word, the rest is read on its own
        RegExpMatch? u = RegExp(r"(?<![a-z])units?(?![a-z])|यूनिट").firstMatch(clause);
        if(u != null && clause.substring(u.end).trim().isNotEmpty){
          queue.insert(0, clause.substring(u.end).trim());
          clause = clause.substring(0, u.end);
        }
        int? n = _number(clause);
        if(n != null && n >= 0 && n <= 99){units[g] = n;}
        continue;
      }
      if(RegExp(r"(nurse|sister|नर्स|सिस्टर)").hasMatch(clause)){
        int? n = _number(clause);
        if(n != null && n <= 99){nurses = n;}
        continue;
      }
      bool hasSuction = _wordRe("suction").hasMatch(clause) || clause.contains("सक्शन");
      List<String> found = [];
      for(String p in pairs){
        String id = p.split("|")[0];
        String w = p.split("|")[1];
        RegExp re = _wordRe(w);
        if(re.hasMatch(clause)){
          if(!found.contains(id)){found.add(id);}
          clause = clause.replaceAll(re, " ");
        }
      }
      // a piece with no item of its own corrects the one before: "Anaesthetist available hai, sorry operation mein hain"
      if(found.isEmpty){
        if(_hasAny(clause, unknowns)){ for(String id in lastFound){items[id] = null;unknown.add(id);} if(lastSuction){suction = "unknown";} }
        else if(_hasAny(clause, negations)){ for(String id in lastFound){items[id] = false;unknown.remove(id);} if(lastSuction){suction = "no";} }
        continue;
      }
      bool? value = _hasAny(clause, unknowns) ? null : !_hasAny(clause, negations);
      for(String id in found){
        items[id] = value;
        if(value == null){unknown.add(id);}else{unknown.remove(id);}
      }
      if(hasSuction){suction = value == null ? "unknown" : (value ? "yes" : "no");}
      lastFound = found;
      lastSuction = hasSuction;
    }
    // "OT free hai, suction nahi hai" or just "suction nahi hai": without working suction the theatre is not ready.
    // "suction status unknown": the theatre cannot be called ready either, so it is cleared to not known
    if(suction == "no"){items["theatre"] = false;unknown.remove("theatre");}
    else if(suction == "unknown" && items["theatre"] != false){items["theatre"] = null;unknown.add("theatre");}
    return CheckinDraft(items: items,nursesOnDuty: nurses,bloodUnits: units,unknown: unknown);
  }

  // Devanagari digits (३) to 0-9
  static String _digits(String text){
    const String dev = "०१२३४५६७८९";
    StringBuffer out = StringBuffer();
    for(String ch in text.split("")){
      int i = dev.indexOf(ch);
      out.write(i >= 0 ? "$i" : ch);
    }
    return out.toString();
  }

  // speech usually comes without commas, so "hai" / "है" also ends a clause ("नहीं है" keeps its "नहीं")
  static List<String> _clauses(String text){
    List<String> out = [];
    for(String part in text.split(RegExp(r"[,.;।\n]|\baur\b|\band\b|\bhai\b|\bhain\b|(?<![\u0900-\u097F])(और|तथा|एवं|हैं|है)(?![\u0900-\u097F])"))){
      if(part.trim().isNotEmpty){out.add(part.trim());}
    }
    return out;
  }

  static RegExp _wordRe(String w){
    if(RegExp(r"^[\x00-\x7F]+$").hasMatch(w)){
      return RegExp("(?<![a-z])${RegExp.escape(w)}(?![a-z])");
    }
    return RegExp(RegExp.escape(w));
  }

  // whole words only, so "ना" does not match inside "नाम"
  static bool _hasAny(String clause,List<String> words){
    for(String n in words){
      RegExp re = RegExp(r"^[\x00-\x7F]+$").hasMatch(n) ? _wordRe(n) : RegExp("(?<![\u0900-\u097F])${RegExp.escape(n)}(?![\u0900-\u097F])");
      if(re.hasMatch(clause)){return true;}
    }
    return false;
  }

  static String? _bloodGroup(String clause){
    RegExpMatch? m = RegExp(r"(?<![a-z\u0900-\u097F])(ab|a|b|o|एबी|ए|बी|ओ)\s*(positive|pos|negative|neg|plus|minus|\+ve|-ve|\+|-|पॉजिटिव|पॉज़िटिव|पोजिटिव|पोज़िटिव|नेगेटिव|निगेटिव|प्लस|माइनस)(?![a-z])").firstMatch(clause);
    if(m == null){return null;}
    String grp = devanagariGroups[m.group(1)!] ?? m.group(1)!.toUpperCase();
    String s = m.group(2)!;
    bool negative = s.startsWith("n") || s.startsWith("-") || s == "minus" || s == "नेगेटिव" || s == "निगेटिव" || s == "माइनस";
    return "$grp${negative ? "-" : "+"}";
  }

  // the last number said wins, so a correction counts: "B positive do nahi zero" is 0
  static int? _number(String clause){
    int? last;
    for(String w in clause.split(RegExp(r"[\s,]+"))){
      if(RegExp(r"^\d+$").hasMatch(w)){last = int.parse(w);}
      else if(numberWords.containsKey(w)){last = numberWords[w];}
      else{
        RegExpMatch? d = RegExp(r"\d+").firstMatch(w);
        if(d != null){last = int.parse(d.group(0)!);}
      }
    }
    return last;
  }
}
