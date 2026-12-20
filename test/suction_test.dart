import 'package:flutter_test/flutter_test.dart';
import 'package:matri_kavach/LabourRoom/Domain/CheckinExtractor.dart';

void main() {
  test('Missing suction must block the combined theatre check', () {
    final draft = CheckinExtractor.extract('OT free hai, suction nahi hai');
    expect(draft.items['theatre'], isNot(true));
  });
}
