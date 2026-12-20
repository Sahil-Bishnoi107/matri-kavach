// A release or profile build always talks to the hosted server; changing that host needs a review here and in test/Url_test.dart
// A debug run uses the dev server (local API through ngrok) unless --dart-define=API_BASE_URL=https://<host>/api is given
// Release: flutter build apk --release --dart-define=BUILD_REF=<git short hash>
const String releaseApi = "https://matri-kavach-api-latest.onrender.com/api";
const String devApi = "https://c6ff-2409-40d6-410-398f-dd4b-8c38-a07e-5b4f.ngrok-free.app/api";
const bool lockedBuild = bool.fromEnvironment("dart.vm.product") || bool.fromEnvironment("dart.vm.profile");
const String requestedApi = String.fromEnvironment("API_BASE_URL", defaultValue: lockedBuild ? releaseApi : devApi);

// a release build pointed anywhere else stops at start instead of shipping with a tunnel; any address must be https://host/api
String selectApi(String requested,{required bool locked}){
  if(locked && requested != releaseApi){throw StateError("Release/profile API must match releaseApi. Rebuild the app.");}
  Uri? u = Uri.tryParse(requested);
  if(u == null || u.scheme != "https" || u.host.isEmpty || u.userInfo.isNotEmpty || u.hasQuery || u.hasFragment || u.path != "/api"){throw const FormatException("Expected https://host/api");}
  return requested;
}

final String apiUrl = selectApi(requestedApi, locked: lockedBuild);
// the ngrok warning header is sent only to a dev tunnel in a debug run
final bool useDevTunnel = !lockedBuild && Uri.parse(apiUrl).host.endsWith(".ngrok-free.app");
const String buildRef = String.fromEnvironment("BUILD_REF", defaultValue: "local");
const String appVersion = "1.0.0";
