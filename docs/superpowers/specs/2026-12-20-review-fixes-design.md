# Review fixes and judges' README

Fixes for the teammate review (Matri-Kavach-Review.zip, 20 Dec 2026), plus a README for hackathon judges.

## Why
The review found real routing and app bugs before submission. Some findings are deliberate choices that judges should read about instead of finding them.

## Approaches
- Voice extraction: on-device LLM, or stronger rules. Chose stronger rules now. The LLM needs a new package and a model of about 1 GB, too risky before submission. The README lists it as the next step.
- Slow first choice (ready in 90 min, backup ready now): ask the nurse, keep the first choice, or pick by time-to-treatment. Chose time-to-treatment: max(drive minutes, ready-in minutes), lowest wins. It is automatic, deterministic and explainable.

## Routing (backend + app copy)
1. The always-ready hospital is off unless Testing:AlwaysReady is set.
2. Only a free ambulance is assigned. If none is free, no ambulance; log it and alert the district.
3. Send re-checks the proposal. If it changed, update the proposal and do not send.
4. A held backup is re-checked before it is confirmed or promoted.
5. Blood: if the emergency needs blood and the group has no units (or no units listed), the hospital is not ready. Check-in keeps explicit zeros.
6. Primary replies "ready in N" while the backup is held: pick the soonest time-to-treatment.

## App
- ServerClock: compare in one clock frame.
- Check-in: success message only after the server saves; failure is shown.
- API log: no bodies; method, url, status, ms only.
- Release signing from key.properties when present.

## Voice parser
- "occupied", "in use", "operation mein" → no.
- "unknown", "pata nahi", "check nahi kiya", "not checked" → not said.
- "kal", "tomorrow", "baad mein", "aayenge" → no.
- "do nahi zero": the last number wins.

## Out of scope (documented)
Server role checks per endpoint; real delivery for family/blood bank/doctor/timeout-call steps; WhatsApp; district officer and EMT roles; on-device LLM.
