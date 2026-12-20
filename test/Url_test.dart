import 'package:flutter_test/flutter_test.dart';
import 'package:matri_kavach/Networking/Url.dart';

void main(){
  const String dev = "https://example.ngrok-free.app/api";

  test("a release build only accepts the hosted server", (){
    expect(selectApi(releaseApi, locked: true), releaseApi);
    for(String x in [dev, "https://other.invalid/api", "http://localhost/api", "https://example.invalid/api/", "https://example.invalid/api?debug=1"]){
      expect(() => selectApi(x, locked: true), throwsStateError, reason: x);
    }
  });

  test("a debug run takes any https://host/api", (){
    expect(selectApi(dev, locked: false), dev);
    expect(selectApi(releaseApi, locked: false), releaseApi);
    for(String x in ["http://example.invalid/api", "https://example.invalid", "https://example.invalid/api?debug=1", "https://example.invalid/api#fragment"]){
      expect(() => selectApi(x, locked: false), throwsFormatException, reason: x);
    }
  });

  test("tests run unlocked, on the dev server; the tunnel header only goes to an ngrok host", (){
    expect(lockedBuild, false);
    expect(apiUrl, devApi);
    expect(useDevTunnel, Uri.parse(devApi).host.endsWith(".ngrok-free.app"));
  });
}