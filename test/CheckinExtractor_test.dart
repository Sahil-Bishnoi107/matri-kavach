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
  test("unmentioned stays null", () {
    CheckinDraft d = CheckinExtractor.extract("OT free hai");
    expect(d.items["usg"], isNull);
    expect(d.items["sncu"], isNull);
    expect(d.nursesOnDuty, isNull);
  });
}
