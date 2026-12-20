import 'package:flutter_test/flutter_test.dart';
import 'package:matri_kavach/Helpers/ServerClock.dart';

void main() {
  // a deadline 120 s after the server's "now" must show about 120 s whatever the phone clock is off by (team review, 20 Dec 2026)
  for(int gap in [-60, 0, 60]){
    test("countdown with the phone $gap s off", () {
      DateTime serverNow = DateTime.now().toUtc().add(Duration(seconds: gap));
      ServerClock.sync(serverNow.toIso8601String());
      int left = ServerClock.parse(serverNow.add(const Duration(seconds: 120)).toIso8601String()).difference(ServerClock.now()).inSeconds;
      expect(left, inInclusiveRange(118, 120));
    });
  }
}
