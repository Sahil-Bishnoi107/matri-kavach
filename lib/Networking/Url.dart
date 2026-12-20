// Set at build time: flutter build apk --release --dart-define=API_BASE_URL=<server>/api --dart-define=BUILD_REF=<git short hash>
// Without API_BASE_URL the app uses the Render server.
const String apiUrl = String.fromEnvironment("API_BASE_URL", defaultValue: "https://matri-kavach-api-latest.onrender.com/api");
const String buildRef = String.fromEnvironment("BUILD_REF", defaultValue: "local");
const String appVersion = "1.0.0";
