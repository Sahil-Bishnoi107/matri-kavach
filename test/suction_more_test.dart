import 'package:flutter_test/flutter_test.dart';
import 'package:matri_kavach/LabourRoom/Domain/CheckinExtractor.dart';

// the theatre item is a free OT with working suction
void main() {
  test("missing suction blocks the theatre", () => expect(CheckinExtractor.extract("OT free hai, suction nahi hai").items["theatre"], false));
  test("broken suction blocks the theatre", () => expect(CheckinExtractor.extract("OT free hai, suction kharab hai").items["theatre"], false));
  test("suction alone missing blocks the theatre", () => expect(CheckinExtractor.extract("suction nahi hai").items["theatre"], false));
  test("suction unknown leaves the theatre not known", () {
    CheckinDraft d = CheckinExtractor.extract("OT free hai, suction status unknown");
    expect(d.items["theatre"], null);
    expect(d.unknown.contains("theatre"), true);
  });
  test("working suction keeps the theatre ready", () => expect(CheckinExtractor.extract("OT free hai, suction available hai").items["theatre"], true));
  test("OT free alone stays ready", () => expect(CheckinExtractor.extract("OT free hai").items["theatre"], true));
}