# Matri-Kavach API (.NET 9 + Neon Postgres)

Layout follows ChatCall.Api: `Controllers/`, `Data/Entities/`, `Dtos/`, `Helpers/`, `Services/`.

## First run

```powershell
cd backend\MatriKavach.Api
dotnet user-secrets set "ConnectionStrings:Default" "Host=<neon host>;Database=<db>;Username=<user>;Password=<password>;SSL Mode=Require"
dotnet run
```

On start it applies the EF migration and seeds the Devgarh district. Swagger is at http://localhost:5080/swagger.
On a server, set the env var `ConnectionStrings__Default` instead.

## Phone to API

```powershell
adb reverse tcp:5080 tcp:5080
flutter run
```

The app reads the server address from `lib/Networking/Url.dart` (`apiUrl`). Put the ngrok or laptop address there, ending in `/api`.

## Endpoints

| | |
|---|---|
| GET /api/district | district, hospitals, check-ins, FULL flags |
| POST /api/district/checkins | labour room check-in (manual or voice) |
| POST /api/district/facilities/{id}/full | press FULL / reopen |
| POST /api/district/reseed | pre-fill the four hospitals with sample check-ins (for a rehearsal only) |
| GET /api/cases | all cases, newest first |
| POST /api/cases | new case from emergency + mother's details |
| POST /api/cases/{id}/change, /send, /reply, /team, /close, /discharge, /feedback | the referral steps |

A background worker checks reply deadlines every second: no reply in 2:00 starts one last minute, and no answer after that moves the case to the backup or the fallback.

## Tests

```powershell
dotnet test backend\MatriKavach.Api.Tests
```

The tests write `contract/*.json`; `flutter test` reads them so the app and API cannot drift apart.

## Calling

Phones call each other over the internet (audio only, Agora carries the sound, SignalR at /hubs/calls rings the other phone). Set the secrets once, never in appsettings.json:

```powershell
dotnet user-secrets set "Agora:AppId" "<32 hex characters>"
dotnet user-secrets set "Agora:AppCertificate" "<32 hex characters>"
```

Without Agora:AppId the call endpoints answer 503.

## Settings

| Setting | Default | What it does |
|---|---|---|
| `Seed:DemoCheckins` | false | pre-fills tonight's check-ins for the four hospitals |
| `Testing:AlwaysReady` | unset | a facility id (e.g. `sdh_kheri`) that always counts as checked in with everything, for demonstrations at any hour |
| `Auth:AdminKey` | unset | enables the account admin endpoints and `POST /api/cases/clear` |

On a server use env vars with `__`, e.g. `Testing__AlwaysReady`. Every API call is logged with method, path, status and time; request and response bodies are logged only in Development, and never for `/api/auth`.
