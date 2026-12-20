# Kavach for mothers (Matri-Kavach)

**Every mother reaches a ready hospital, on the first try.**

A mother bleeding after delivery at a rural primary health centre (PHC) often reaches a hospital that cannot treat her: no anaesthetist tonight, no blood of her group, theatre busy. Every wrong hospital costs an hour she may not have.

Kavach connects the PHC nurse, the labour rooms of the district's hospitals and the 108 ambulance. The nurse picks the emergency. The app proposes the nearest hospital that has said it is ready for *that* emergency tonight, asks it and a backup at the same time, and sends the ambulance at once.

Team InnoVerse · iQOO Builders Cup · HealthTech track

---

## How a referral works

1. **Shift check-in (labour room).** At the start of each shift, every labour room says what it has: obstetrician, anaesthetist, theatre, HDU bed, blood units per group, drugs, and so on (17 items). They can tap through the list or **speak it** in Hindi or English. A check-in counts for 8 hours. A labour room can also press **Full** for 2 hours.
2. **New emergency (nurse).** The nurse picks one of six emergencies (heavy bleeding after delivery, fits/eclampsia, obstructed labour, bleeding before delivery, fever after delivery, newborn emergency) and enters the mother's name, age and blood group.
3. **Proposal (rules, not AI).** Each emergency has a fixed list of what the hospital must have. A hospital is skipped if it is Full, has no check-in this shift, is missing an item, or has not listed units of her blood group. The nearest ready hospital is proposed and the next one is the backup. If none is ready, the medical college (GMC Rajnagar) is the fallback and the district officer is alerted. The nurse sees *why* each hospital was skipped.
4. **Send.** The server checks the hospitals again first. If one went Full since the proposal, the referral is not sent and the nurse sees the new proposal. Otherwise a **free** 108 ambulance is dispatched (never one already on another case; if none is free the district is alerted), and the first choice and the backup are both asked.
5. **Replies.** Each labour room has 2 minutes to answer **All ready**, **Ready in N min** or **Not available**. With no answer it gets 1 more minute, then the case moves on to the next ready hospital. The nurse can call the labour room from the app at any time.
   - First choice says yes: confirmed; the backup is released.
   - Backup says yes first: it is **held**, and takes over if the first choice says no. It is checked again before it takes over.
   - First choice says "ready in 90 min" while the held backup could treat her sooner: **the nurse chooses**. Both hospitals stay held and the nurse sees each one's drive time, "ready in" time and when she could be treated. The app shows the comparison but never picks. If the chosen hospital went Full meanwhile, the choice is refused and the nurse is told.
6. **Arrival.** The labour room taps **Team ready**. The nurse records arrival and whether everything really was ready. A "not ready" answer is reported to the district as a mismatch.

The nurse can cancel a referral until a hospital has said yes (with a confirmation step). Every step is written to the case timeline, with who did it and when.

### Why the AI never picks the hospital

Routing is plain, deterministic rules (`backend/MatriKavach.Api/Services/RoutingEngine.cs`, mirrored in `lib/Referral/Domain/RoutingEngine.dart`). The same inputs always give the same hospital, and every skip has a reason a nurse can read. AI-style help is used only to *fill in the check-in* from speech, and a person always confirms what it understood before it is saved.

---

## Roles and test accounts

Each person signs in with a phone number and password and lands on their own home screen. All people and numbers are made up (90000-series numbers). Every account's password is `12345678`.

| Role | Who | Phone |
|---|---|---|
| Nurse | Sister Kavitha, PHC Rampur | 90000 00001 |
| Labour room | DH Devgarh | 90000 00003 |
| Labour room | SDH Kheri | 90000 00004 |
| Labour room | CHC Sonpur | 90000 00002 |
| Labour room | GMC Rajnagar (fallback) | 90000 00005 |
| Ambulance | 108 Ambulance 1 | 90000 00006 |
| Ambulance | 108 Ambulance 2 | 90000 00008 |

The app remembers the sign-in (token in the phone's secure storage) and opens straight on the role's home.

---

## Voice check-in

The labour room speaks the shift note, for example *"ओटी तैयार है, बेहोशी वाले डॉक्टर नहीं हैं, बी पॉजिटिव तीन यूनिट, चार नर्स ड्यूटी पर हैं"*.

1. The phone's own speech recogniser turns speech into text (online when there is internet, the phone's offline speech pack otherwise).
2. An on-phone parser (`lib/LabourRoom/Domain/CheckinExtractor.dart`) turns the text into the checklist. It knows Hindi, Hinglish and English words for every item, Hindi numbers, and blood groups as spoken. It reads "nahi / busy / occupied / kal aayenge" as **no**, "pata nahi / check nahi kiya / unknown" as **not said**, and a correction like "do nahi zero" as 0.
3. The app shows the list it understood and reads it back aloud. The labour room confirms or edits before saving.

**Honest status:** this step is a rule-based parser, not a language model. It works offline and is covered by unit tests, but it can miss unusual phrasing, which is why a person always checks the read-back. The next step is an on-device language model for extraction, with this parser kept as the offline fallback.

---

## What is real and what is recorded only

| Step | Status |
|---|---|
| Routing, proposal, backup, reply timers, escalation | Real, on the server |
| Ambulance assignment | Real, one ambulance per open case |
| New referrals on labour-room and ambulance phones | Real: the apps follow the server every 2 seconds |
| Calls between nurse, labour room and ambulance | Real internet calls (Agora audio, SignalR ringing, Firebase push to wake a phone) |
| No reply after 2 minutes | One more minute, then the next hospital; written to the timeline. No call is placed automatically: the nurse can call the labour room from the app |
| Family told, blood bank hold, doctor summary, district officer alert | **Recorded in the timeline only.** No SMS or message is sent in this version |
| WhatsApp | Not part of this app |

### Settings used for the demonstration

- **One always-ready hospital (off by default).** For live demonstrations at any hour, the server can treat one hospital as checked in with everything. Turn it on with `Testing__AlwaysReady=sdh_kheri`. Leave it unset for real behaviour. When it is on, the nurse's hospital list marks that hospital "Always ready (test setting)", so it is never mistaken for a real check-in.
- **Sample check-ins.** `Seed__DemoCheckins=true` pre-fills tonight's check-ins for the four hospitals.

---

## Architecture

- **App:** Flutter (Android first), Bloc, Dio, Hindi and English throughout, main buttons at least 56 dp.
- **Server:** .NET 9 Web API, PostgreSQL (Neon) with EF Core migrations, SignalR for call signalling, Agora for audio, Firebase Cloud Messaging for wake-ups. Swagger at `/swagger`.
- The server owns every rule and timer, so all phones see the same case. The app keeps a copy of the routing rules only to show statuses instantly; tests keep the two in step.
- Logs never contain sign-in data. Outside development, they contain no request or response bodies.

```
lib/                          Flutter app, one folder per feature (Auth, Nurse, LabourRoom, Driver, Referral, Call, ...)
backend/MatriKavach.Api       .NET API (Controllers, Services, Data, Dtos)
backend/MatriKavach.Api.Tests routing, referral and review regression tests
test/                         Flutter unit tests (routing, voice parser, clock, API contract)
```

## Running it

Server (needs a PostgreSQL connection string):

```powershell
cd backend\MatriKavach.Api
dotnet user-secrets set "ConnectionStrings:Default" "<postgres connection string>"
dotnet run
```

App: `flutter run` uses the Render server. To point a build at another server and stamp it with the git revision:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://matri-kavach-api-latest.onrender.com/api --dart-define=BUILD_REF=<git short hash>
```

The sign-in screen shows the version, build revision and server, and `GET /api/health` shows the server's revision (`BUILD_REF`, set with `docker build --build-arg BUILD_REF=<git short hash>`). Matching the two tells you a phone and the server run the same code. More server settings are in `backend/README.md`.

Tests:

```powershell
dotnet test backend\MatriKavach.sln
flutter test
```

## Known limits

- Server endpoints do not yet check which role may call them (sign-in exists; per-endpoint role checks are next).
- Family, blood bank, doctor and district messages are recorded, not delivered (see above).
- Two roles are planned but not built: district officer and EMT.
- Drive times are estimates from distance (30 km/h with a road factor), not live ambulance GPS.
- Two SEND taps at exactly the same moment are not guarded by the database, so a double ambulance booking under that race is still possible. One send at a time is always safe.
- A lost response is not retried with an operation id: the app says "Not saved" and the user tries again.

## Next

1. On-device language model for voice check-in.
2. District officer and EMT screens.
3. SMS to the family and the blood bank.
4. Live ambulance location for real arrival times.
