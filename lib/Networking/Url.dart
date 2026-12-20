// Set at build time: flutter build apk --release --dart-define=API_BASE_URL=<server>/api --dart-define=BUILD_REF=<git short hash>
// Without API_BASE_URL the app uses the dev server (your local API through ngrok). Render: https://matri-kavach-api-latest.onrender.com/api
const String apiUrl = String.fromEnvironment("API_BASE_URL", defaultValue: "https://c6ff-2409-40d6-410-398f-dd4b-8c38-a07e-5b4f.ngrok-free.app/api");
const String buildRef = String.fromEnvironment("BUILD_REF", defaultValue: "local");
const String appVersion = "1.0.0";
