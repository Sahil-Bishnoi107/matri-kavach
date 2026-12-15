import 'package:matri_kavach/Referral/Domain/Checklists.dart';

class CheckinDraft{
  Map<String, bool?> items;
  int? nursesOnDuty;
  Map<String, int> bloodUnits;
  CheckinDraft({required this.items,required this.nursesOnDuty,required this.bloodUnits});
}

// Layer A rule parser: synonyms + negation per clause. The on-device LLM replaces it in Round 2 and falls back to it.
class CheckinExtractor{
  static const Map<String, List<String>> synonyms = {
    "obstetrician": ["obstetrician", "gynaecologist", "gynecologist", "gynae doctor", "gyne doctor", "gynae", "gyne", "obg", "ob gyn", "lady doctor", "गायनी", "स्त्री रोग"],
    "anaesthetist": ["anaesthetist", "anesthetist", "anaesthesia doctor", "anesthesia doctor", "anaesthesia", "anesthesia", "behoshi wale doctor", "behoshi", "एनेस्थेटिस्ट", "बेहोशी"],
    "paed": ["paediatrician", "pediatrician", "child doctor", "bachcho ke doctor", "bacchon ke doctor", "paed", "peds", "बच्चों के डॉक्टर", "शिशु रोग"],
    "theatre": ["operation theatre", "operating theatre", "operation theater", "theatre", "theater", "ot", "ऑपरेशन थिएटर", "ओटी"],
    "hdu": ["hdu bed", "icu bed", "hdu", "icu", "एचडीयू", "आईसीयू"],
    "sncu": ["sncu bed", "sncu", "newborn unit", "एसएनसीयू"],
    "bed": ["post-op bed", "post op bed", "postop bed", "bed", "बेड"],
    "blood": ["cross match", "cross-match", "crossmatch", "blood", "khoon", "खून", "ब्लड"],
    "uterotonics": ["uterotonics", "oxytocin", "misoprostol", "tranexamic acid", "tranexamic", "txa", "ऑक्सीटोसिन"],
    "iv": ["iv fluids", "iv fluid", "fluids", "cannulas", "cannula", "drip", "आईवी"],
    "mgso4": ["magnesium sulphate", "magnesium sulfate", "mag sulph", "magsulf", "mgso4", "magnesium", "मैग्नीशियम"],
    "antihtn": ["labetalol", "nifedipine", "bp medicine", "bp ki dawa", "bp drugs"],
    "antibiotics": ["antibiotics", "antibiotic", "एंटीबायोटिक"],
    "airway": ["oxygen", "suction", "bag mask", "ambu bag", "monitor", "ऑक्सीजन"],
    "lab": ["laboratory", "lab", "लैब"],
    "usg": ["ultrasound", "sonography", "usg", "अल्ट्रासाउंड"],
    "newborn": ["newborn resuscitation corner", "newborn resuscitation", "resuscitation corner", "newborn corner", "baby corner", "nbcc"],
  };

  static const List<String> negations = ["nahi", "nahin", "nai", "नहीं", "नही", "not", "no", "khatam", "खत्म", "busy", "leave", "kharab", "खराब", "unavailable", "absent", "out of stock", "band", "बंद"];

  static const Map<String, int> numberWords = {
    "ek": 1, "do": 2, "teen": 3, "char": 4, "chaar": 4, "paanch": 5, "panch": 5, "chhe": 6, "saat": 7, "aath": 8, "nau": 9, "das": 10,
    "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10,
    "एक": 1, "दो": 2, "तीन": 3, "चार": 4, "पांच": 5, "पाँच": 5,
  };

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

    for(String raw in _clauses(transcript.toLowerCase())){
      String clause = raw;
      String? g = _bloodGroup(clause);
      if(g != null){
        int? n = _number(clause);
        if(n != null && n >= 0 && n <= 99){units[g] = n;}
        continue;
      }
      if(RegExp(r"(nurse|sister|नर्स)").hasMatch(clause)){
        int? n = _number(clause);
        if(n != null && n <= 99){nurses = n;}
        continue;
      }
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
      if(found.isEmpty){continue;}
      bool neg = _hasNegation(clause);
      for(String id in found){
        items[id] = !neg;
      }
    }
    return CheckinDraft(items: items,nursesOnDuty: nurses,bloodUnits: units);
  }

  static List<String> _clauses(String text){
    List<String> out = [];
    for(String part in text.split(RegExp(r"[,.;।\n]|\baur\b|\band\b|और"))){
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

  static bool _hasNegation(String clause){
    for(String n in negations){
      if(_wordRe(n).hasMatch(clause)){return true;}
    }
    return false;
  }

  static String? _bloodGroup(String clause){
    RegExpMatch? m = RegExp(r"(?<![a-z])(ab|a|b|o)\s*(positive|pos|negative|neg|\+ve|-ve|\+|-)(?![a-z])").firstMatch(clause);
    if(m == null){return null;}
    String sign = m.group(2)!.startsWith("n") || m.group(2)!.startsWith("-") ? "-" : "+";
    return "${m.group(1)!.toUpperCase()}$sign";
  }

  static int? _number(String clause){
    RegExpMatch? d = RegExp(r"\d+").firstMatch(clause);
    if(d != null){return int.parse(d.group(0)!);}
    for(String w in clause.split(RegExp(r"\s+"))){
      if(numberWords.containsKey(w)){return numberWords[w];}
    }
    return null;
  }
}
