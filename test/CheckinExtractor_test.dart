import 'package:flutter_test/flutter_test.dart';
import 'package:matri_kavach/LabourRoom/Domain/CheckinExtractor.dart';

void main() {
  void check(String text,Map<String, bool> expected,{int? nurses,Map<String, int>? units}){
    CheckinDraft d = CheckinExtractor.extract(text);
    d.items.forEach((id, v){
      expect(v, expected[id], reason: "$id in \"$text\"");
    });
    if(nurses != null){expect(d.nursesOnDuty, nurses, reason: "nurses in \"$text\"");}
    if(units != null){expect(d.bloodUnits, units, reason: "units in \"$text\"");}
  }

  test("step 5 check", () => check("Anaesthetist nahi hai, OT free hai, B positive ke 3 unit", {"anaesthetist": false, "theatre": true}, units: {"B+": 3}));
  test("prompt example 1", () => check("Gynae doctor hai, anaesthetist bhi hai, OT free hai, B positive ke 3 unit, O positive 2, HDU bed nahi hai, 3 nurses duty pe.",
      {"obstetrician": true, "anaesthetist": true, "theatre": true, "hdu": false}, nurses: 3, units: {"B+": 3, "O+": 2}));
  test("prompt example 2", () => check("Anaesthetist leave pe hai. Oxytocin, magsulf, IV fluids sab stock mein. Ultrasound kharab hai.",
      {"anaesthetist": false, "uterotonics": true, "mgso4": true, "iv": true, "usg": false}));
  test("english all present", () => check("Obstetrician present and anaesthetist present, theatre free", {"obstetrician": true, "anaesthetist": true, "theatre": true}));
  test("english negation", () => check("No anaesthetist tonight", {"anaesthetist": false}));
  test("not there", () => check("Paediatrician is not there", {"paed": false}));
  test("hdu bed does not mark post-op bed", () => check("HDU bed free", {"hdu": true}));
  test("post-op bed", () => check("post op bed free hai", {"bed": true}));
  test("icu busy", () => check("ICU bed busy hai", {"hdu": false}));
  test("sncu", () => check("SNCU bed available", {"sncu": true}));
  test("blood crossmatch", () => check("cross match ho jayega, blood hai", {"blood": true}));
  test("mgso4 khatam", () => check("magnesium sulphate khatam ho gaya", {"mgso4": false}));
  test("bp drugs", () => check("labetalol hai", {"antihtn": true}));
  test("antibiotics", () => check("antibiotics stock mein hai", {"antibiotics": true}));
  test("oxygen and monitor", () => check("oxygen hai aur monitor kharab hai", {"airway": false}));
  test("lab band", () => check("lab band hai", {"lab": false}));
  test("newborn corner", () => check("newborn corner ready", {"newborn": true}));
  test("hindi devanagari negation", () => check("एनेस्थेटिस्ट नहीं है", {"anaesthetist": false}));
  test("hindi devanagari yes", () => check("ऑक्सीजन है", {"airway": true}));
  test("number words for blood and nurses", () => check("O negative do unit, teen nurses", {}, nurses: 3, units: {"O-": 2}));
  test("AB positive", () => check("AB positive 1 unit", {}, units: {"AB+": 1}));
  test("hindi note without commas", () => check("ओटी तैयार है बेहोशी वाले डॉक्टर नहीं हैं बी पॉजिटिव तीन यूनिट दो नर्स",
      {"theatre": true, "anaesthetist": false}, nurses: 2, units: {"B+": 3}));
  test("hindi full note", () => check("गायनी डॉक्टर ड्यूटी पर हैं, एचडीयू बेड खाली नहीं है, ऑक्सीटोसिन और मैग्नीशियम सल्फेट स्टॉक में है, अल्ट्रासाउंड खराब है, लैब चालू है",
      {"obstetrician": true, "hdu": false, "uterotonics": true, "mgso4": true, "usg": false, "lab": true}));
  test("hindi hdu bed does not mark post-op bed", () => check("एचडीयू बेड है", {"hdu": true}));
  test("hindi bed free is yes", () => check("बेड खाली है", {"bed": true}));
  test("hindi leave and busy", () => check("बच्चों के डॉक्टर छुट्टी पर हैं, आईसीयू व्यस्त है", {"paed": false, "hdu": false}));
  test("hindi drugs and equipment", () => check("बीपी की दवा है, एंटीबायोटिक्स हैं, ड्रिप है, सक्शन है, नवजात कॉर्नर तैयार है",
      {"antihtn": true, "antibiotics": true, "iv": true, "airway": true, "newborn": true}));
  test("hindi blood groups", () => check("ओ नेगेटिव दो यूनिट, एबी पॉज़िटिव 1 यूनिट, ए माइनस पाँच", {}, units: {"O-": 2, "AB+": 1, "A-": 5}));
  test("devanagari digits and big hindi numbers", () => check("बी पॉजिटिव ३ यूनिट, आठ नर्स", {}, nurses: 8, units: {"B+": 3}));
  test("mixed script", () => check("OT free है anaesthetist नहीं है B positive 4 unit", {"theatre": true, "anaesthetist": false}, units: {"B+": 4}));
  test("ना only as a whole word", () => check("ऑक्सीजन का नाम लिखा है", {"airway": true}));
  test("english with plus", () => check("O plus two units", {}, units: {"O+": 2}));
  test("page example hindi", () => check("ओटी तैयार है, बेहोशी वाले डॉक्टर नहीं हैं, एचडीयू बेड खाली है, ऑक्सीटोसिन स्टॉक में है, अल्ट्रासाउंड खराब है, बी पॉजिटिव तीन यूनिट, ओ पॉजिटिव दो यूनिट, चार नर्स ड्यूटी पर हैं।",
      {"theatre": true, "anaesthetist": false, "hdu": true, "uterotonics": true, "usg": false}, nurses: 4, units: {"B+": 3, "O+": 2}));
  test("page example english", () => check("Theatre is free, anaesthetist is not here, HDU bed free, oxytocin in stock, ultrasound not working, B positive 3 units, O positive 2 units, 4 nurses on duty.",
      {"theatre": true, "anaesthetist": false, "hdu": true, "uterotonics": true, "usg": false}, nurses: 4, units: {"B+": 3, "O+": 2}));
  // team review, 20 Dec 2026: busy, unsure, later and corrected statements
  test("review: occupied is no", () => check("OT occupied", {"theatre": false}));
  test("review: unknown stays blank", () => check("OT status unknown", {}));
  test("review: coming tomorrow is no", () => check("Anaesthetist kal aayenge", {"anaesthetist": false}));
  test("review: missing suction blocks the theatre", () => check("OT free hai, suction nahi hai", {"theatre": false, "airway": false}));
  test("review: corrected number", () => check("B positive do nahi zero hai", {}, units: {"B+": 0}));
  test("review: english no", () => check("No anaesthetist tonight", {"anaesthetist": false}));
  test("review: no commas", () => check("Anaesthetist nahi hai OT free hai", {"anaesthetist": false, "theatre": true}));
  test("review: not checked stays blank", () => check("ICU abhi check nahi kiya", {}));
  test("review: correction in the next part", () => check("Anaesthetist available hai, sorry operation mein hain", {"anaesthetist": false}));
  test("review: full note", () => check("OT free hai. Anaesthetist nahi hai. B positive do unit hain. ICU abhi check nahi kiya.",
      {"theatre": true, "anaesthetist": false}, units: {"B+": 2}));
  test("no after hai", () => check("OT hai nahi", {"theatre": false}));
  test("hindi unsure stays blank", () => check("अल्ट्रासाउंड का पता नहीं", {}));
  test("hindi later is no", () => check("बच्चों के डॉक्टर कल आएंगे", {"paed": false}));
  test("unmentioned stays null", () {
    CheckinDraft d = CheckinExtractor.extract("OT free hai");
    expect(d.items["usg"], isNull);
    expect(d.items["sncu"], isNull);
    expect(d.nursesOnDuty, isNull);
  });
}
