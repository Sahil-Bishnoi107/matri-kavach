<div align="center">

# 🛡️ Matri-Kavach

### Every Mother Deserves a Ready Hospital.

**Real-time maternal emergency referral and hospital readiness coordination for rural India.**

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![.NET](https://img.shields.io/badge/.NET_9-512BD4?style=for-the-badge&logo=dotnet&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?style=for-the-badge&logo=postgresql&logoColor=white)
![Android](https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)

![Tests](https://img.shields.io/badge/Backend_Tests-67%2F67_Passed-success)
![Simulation](https://img.shields.io/badge/Simulated_Cases-20%2C000-blue)
![Languages](https://img.shields.io/badge/Languages-English_%7C_Hindi-orange)
![Status](https://img.shields.io/badge/Status-Working_Prototype-007567)

**Team InnoVerse | iQOO Builders Cup | HealthTech**

[Problem](#-the-problem) •
[Solution](#-our-solution) •
[Architecture](#%EF%B8%8F-system-architecture) •
[Validation](#-testing-and-validation) •
[Business Model](#-business-model) •
[Getting Started](#-getting-started)

</div>

---

## 🌙 The Problem

### 10:41 PM. A rural primary health centre. A mother starts bleeding heavily.

Lakshmi has just delivered her baby. She needs emergency care.

The nearest hospital is only nine kilometres away.

But tonight, its operating theatre is unavailable, an anaesthetist is missing, and the required blood group is unavailable.

The ambulance reaches the hospital. Lakshmi is referred again.

**What if the healthcare team could know all of this before the first journey?**

<sub>This illustrative scenario captures the problem Matri-Kavach addresses.</sub>

> *"Whichever hospital we take them to, we don't know if a doctor is available there or not."*
>
> — Auxiliary Nurse Midwife, Andhra Pradesh, seven years of experience

Maternal emergency referrals face several coordination challenges:

- Limited visibility into hospital readiness
- Repeated phone calls during emergencies
- Unconfirmed receiving hospitals
- Uncertainty around blood, specialists and operating theatres
- Delayed communication between healthcare teams
- Limited visibility into referral outcomes

---

## 💡 Our Solution

**Matri-Kavach is a readiness-based maternal emergency referral coordination platform.**

It connects referring nurses, receiving hospitals, ambulance teams and district health officers through one shared referral workflow.

The platform evaluates the resources a specific emergency needs, recommends an eligible hospital, requests confirmation and tracks the referral through arrival.

> ### Our core question
> **Which hospital can actually receive this mother, for this emergency, right now?**

---

## 📱 Experience the Prototype

Judges can explore the app without typing a phone number or password.

Select a role under **Try a test account**, then tap **Sign in**.

| Role | Explore |
|---|---|
| 👩‍⚕️ **Nurse** | Create referrals, compare hospitals and track responses |
| 🏥 **Labour Room** | Update readiness and respond to incoming emergencies |
| 🚑 **Ambulance** | View assigned trips and referral destinations |
| 📊 **District Officer** | Explore readiness gaps, referral reports and financial insights |

### Recommended Demo Flow

1. Sign in as a **Nurse**.
2. Select an emergency.
3. Enter fictional patient details.
4. Review the recommended hospital.
5. Inspect why other hospitals were skipped.
6. Send the referral.
7. Sign in as the receiving hospital's **Labour Room** and open the incoming request.
8. Confirm availability or decline.
9. Observe the updated referral timeline.
10. Sign in as **District Officer** and explore the insights.

> [!NOTE]
> The demonstration uses synthetic patient and facility data. Ambulance assignments are simulated.

---

## ⚡ Key Features

### 01 · Emergency-Specific Hospital Matching

Six emergency-specific readiness checklists, each with its own resource requirements:

| Emergency | Description |
|---|---|
| **PPH** | Heavy bleeding after delivery |
| **Eclampsia** | Fits or seizures associated with pregnancy |
| **Obstructed Labour** | Labour complications |
| **APH** | Bleeding before delivery |
| **Postpartum Fever** | Fever after delivery |
| **Newborn Emergency** | Emergency neonatal care requirements |

### 02 · Dynamic Hospital Readiness

Hospitals update their available resources every shift:

- 17 readiness inputs
- Eight-hour check-in validity
- Temporary capacity restrictions ("Full for 2 hours")
- Blood group availability
- Specialist availability
- Operating theatre status
- Medicine and equipment availability

The server rechecks readiness immediately before sending a referral.

### 03 · Voice-Assisted Shift Check-In

Staff enter shift information by voice or by typing, in **English**, **Hindi** or a mix of both. They review the interpreted checklist before submitting.

### 04 · Parallel Hospital Coordination

The system asks the primary hospital and an eligible backup at the same time. Receiving hospitals reply with:

- ✅ **All ready**
- ⏳ **Ready in a set number of minutes**
- ❌ **Not available**

If a hospital does not respond, the system follows its escalation and fallback workflow.

### 05 · Ambulance Coordination

- Available ambulance assignment
- Referral-linked trip information
- Concurrent assignment safeguards
- District alerts when no ambulance is available
- Estimated travel time

### 06 · Human-in-the-Loop Decisions

When hospitals offer different preparation and travel times, the nurse compares the options and makes the final choice.

### 07 · District Intelligence

District health officers can explore hospital readiness gaps, referral activity, resource shortages, reporting inconsistencies, estimated operational costs and potential return on investment.

### 08 · Closed-Loop Referrals

The workflow continues past the recommendation: the receiving team reports preparation status, and the referring nurse records arrival and actual readiness. Readiness mismatches are flagged for district review.

---

## 🧠 What Makes Matri-Kavach Different?

| Traditional Referral Workflow | Matri-Kavach |
|---|---|
| Distance-based hospital selection | Emergency-specific readiness matching |
| Multiple sequential phone calls | Coordinated primary and backup requests |
| Uncertain hospital availability | Time-limited shift readiness reports |
| Manual follow-up | Structured referral timeline |
| Limited explanation | Transparent hospital selection reasons |
| Fragmented operational records | District-level reporting |
| Untracked readiness mismatches | Arrival-based readiness feedback |

### Explainable by Design

- Hospital selection runs on **deterministic routing rules**. AI never chooses the hospital.
- Speech assistance only helps staff enter information; the routing engine evaluates explicit readiness requirements.
- Every skipped hospital has an inspectable reason.
- Healthcare professionals keep oversight of every clinical and referral decision.

---

## 🏗️ System Architecture

```mermaid
flowchart TD
    A[Flutter Mobile Application]

    A --> B[Nurse]
    A --> C[Labour Room]
    A --> D[Ambulance]
    A --> E[District Officer]

    B --> F[ASP.NET Core Web API]
    C --> F
    D --> F
    E --> F

    F --> G[Readiness Engine]
    F --> H[Referral Management]
    F --> I[Ambulance Assignment]
    F --> J[District Analytics]

    G --> K[(PostgreSQL)]
    H --> K
    I --> K
    J --> K

    F --> L[SignalR]
    F --> M[Agora Audio]
    F --> N[Firebase Cloud Messaging]
```

### Technology Stack

| Layer | Technology |
|---|---|
| Mobile Application | Flutter & Dart |
| State Management | Flutter Bloc |
| API Communication | Dio |
| Backend | ASP.NET Core 9 |
| Database | PostgreSQL |
| ORM | Entity Framework Core |
| Real-time Call Signalling | SignalR |
| Audio Communication | Agora |
| Push Notifications | Firebase Cloud Messaging |
| Database Hosting | Neon |
| Backend Hosting | Render |
| API Documentation | Swagger |

<sub>Calling and notification features depend on external service configuration.</sub>

---

## 🔄 Referral Lifecycle

```mermaid
flowchart TD
    A[Hospital Shift Check-In] --> B[Emergency Reported]
    B --> C[Evaluate Emergency Checklist]
    C --> D{Eligible Hospital Available?}

    D -->|Yes| E[Recommend Hospital and Backup]
    D -->|No| F[Referral Centre and District Alert]

    E --> G[Revalidate Availability]
    G --> H[Send Referral]
    G --> I[Assign Available Ambulance]

    H --> J{Hospital Response}

    J -->|Ready| K[Confirm Destination]
    J -->|Delayed| L[Compare Available Options]
    J -->|Unavailable| M[Recheck Backup]
    J -->|Timeout| M

    L --> K
    M --> N{Backup Available?}

    N -->|Yes| K
    N -->|No| F

    K --> O[Record Arrival]
    O --> P[Verify Actual Readiness]
    P --> Q[District Reporting]
```

---

## 📊 Testing and Validation

### 🗣️ Stakeholder Feedback

Matri-Kavach was informed by an interview and prototype demonstration with an Auxiliary Nurse Midwife from Andhra Pradesh.

**K. Bharathamma** · seven years of experience · PHC Laveru, Srikakulam · took part in a recorded prototype demonstration

The interview highlighted uncertainty around hospital availability and the value of reaching an appropriate facility on the first attempt.

### 🩺 Clinical Contribution

**Moulvi Gufran** contributed six emergency-specific readiness checklists and clinical workflow inputs. Further specialist validation is planned before supervised clinical deployment.

### 📞 Real-Phone Prototype Testing

An earlier WhatsApp-based prototype was tested on separate phones. In one demonstration:

- the primary hospital declined the referral,
- the system redirected the request, and
- the backup hospital confirmed within about one minute.

### ✅ Automated Backend Testing

| Metric | Result |
|---|---:|
| Backend tests executed | 67 |
| Passed | 67 |
| Failed | 0 |
| Pass rate | **100%** |

Recorded against commit [`4938990`](https://github.com/Sahil-Bishnoi107/matri-kavach/commit/4938990a4d11296be1aa9c9f1d89b3ad2dae80a2).

Coverage includes hospital routing, readiness evaluation, concurrent ambulance requests, referral state transitions, backup hospital handling, late responses, database migrations, district insights and regression scenarios.

<sub>These results cover the recorded backend test run. Full mobile and field validation remain separate activities.</sub>

---

## 📈 Impact Simulation

### 20,000 Simulated Night-Time Emergencies

The team evaluated the referral approach on synthetic emergency scenarios.

| Performance Indicator | Baseline | Matri-Kavach |
|---|---:|---:|
| First hospital ready | 52% | **97%** |
| Average time to a ready hospital | 131 min | **63 min** |
| First-hospital readiness improvement | — | **+45 percentage points** |
| Average time reduction | — | **68 minutes** |

**Modelled outcomes**

- About 52% less average time to reach a ready hospital
- Higher probability of reaching a prepared facility on the first journey
- Potential reduction in avoidable repeat transfers

> [!IMPORTANT]
> **Evidence disclaimer:** These figures are simulation outputs on synthetic data. They are not measured clinical outcomes, verified patient savings or mortality reduction claims.

---

## 💼 Business Model

### District-Level Healthcare Infrastructure

Matri-Kavach follows a proposed **B2G subscription model** designed for district-level adoption.

**Potential customers:** District Health Departments · State Health Missions · Government Healthcare Networks · Maternal Healthcare Programmes · Rural Healthcare Organisations

### Proposed Pricing

| Component | Estimated Value |
|---|---:|
| 90-day district pilot | ₹75,000 |
| Annual district subscription | ₹4,80,000 |
| Monthly subscription equivalent | ₹40,000 |
| Estimated monthly delivery cost | ₹25,000 |
| Supported facilities | Up to 50 |
| Direct charge to mothers | **₹0** |

### Illustrative Return on Investment

Assuming an avoidable repeat ambulance journey costs ₹1,500:

| Avoided Trips / Month | Estimated Monthly Savings |
|---|---:|
| 20 | ₹30,000 |
| **27** | **₹40,500** |
| 40 | ₹60,000 |
| 50 | ₹75,000 |

At these assumptions, avoiding **27 repeat transfers a month** covers the proposed subscription fee through transport savings alone.

<sub>Pricing, operating costs and transport savings require validation with district stakeholders.</sub>

---

## 🗺️ Proposed 90-Day Pilot

**Proposed location:** Ranchi, Jharkhand

**Pilot network:** 5 Primary Health Centres · 2 Community Health Centres · 1 District Hospital · 1 Referral Centre · 1 Ambulance Unit

| Phase | Timeline | Activities |
|---|---|---|
| **Preparation** | Days 1–30 | Baseline assessment, clinical review and staff training |
| **Evaluation** | Days 31–75 | Shadow monitoring and approved supervised testing |
| **Assessment** | Days 76–90 | Impact measurement, cost analysis and stakeholder feedback |

**Success metrics:** first-facility readiness rate · hospital confirmation time · repeat referral rate · referral closure rate · readiness mismatch rate · staff adoption · cost per completed referral

<sub>The proposed pilot is subject to institutional approval, clinical review and partner participation.</sub>

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (Dart ^3.13.5)
- .NET 9 SDK
- PostgreSQL
- Android Studio or the Android SDK
- Git

### 1. Clone the repository

```bash
git clone https://github.com/Sahil-Bishnoi107/matri-kavach.git
cd matri-kavach
```

### 2. Install Flutter dependencies

```bash
flutter pub get
```

### 3. Configure and start the backend

```bash
cd backend/MatriKavach.Api
dotnet user-secrets set "ConnectionStrings:Default" "Host=localhost;Database=matri_kavach_dev;Username=YOUR_USER;Password=YOUR_PASSWORD"
dotnet run --launch-profile http
```

API documentation: `http://localhost:5080/swagger`

### 4. Run the mobile app

From the repository root, point the app at your reachable HTTPS development API:

```bash
flutter run --dart-define=API_BASE_URL=https://your-dev-host.example/api
```

### 5. Build the release APK

```bash
flutter build apk --release
```

Release builds use the configured hosted API.

### 6. Run the automated tests

```bash
dotnet test backend/MatriKavach.sln
flutter test
```

<sub>PostgreSQL integration tests need a disposable local database. Check skipped tests when comparing results.</sub>

---

## 📂 Repository Structure

```text
matri-kavach/
├── android/
├── assets/                  # SVGs, fonts, Hindi translations
├── backend/
│   ├── MatriKavach.Api/
│   │   ├── Controllers/
│   │   ├── Services/
│   │   ├── Data/
│   │   └── Dtos/
│   ├── MatriKavach.Api.Tests/
│   └── MatriKavach.sln
├── lib/
│   ├── Auth/                # sign-in, test accounts
│   ├── Nurse/               # emergency picker, patient form, proposal
│   ├── LabourRoom/          # incoming referrals, shift check-in, voice
│   ├── Driver/              # ambulance trips
│   ├── District/            # facilities and readiness data
│   ├── Insights/            # district report, ROI, evidence
│   ├── Referral/            # referral cases and status
│   ├── Timeline/
│   ├── Call/                # SignalR + Agora calling
│   ├── Common/  Helpers/  Home/  Language/  Networking/
│   └── main.dart
├── test/
├── docs/
├── pubspec.yaml
└── README.md
```

---

## 🔐 Privacy and Responsible Design

Matri-Kavach is built with healthcare privacy and clinical accountability in mind:

- Synthetic demonstration data
- Role-specific interfaces
- Secure local token storage
- Human-reviewed voice input
- Explainable routing decisions
- Case-specific referral timelines
- Server-side readiness revalidation

<sub>Before real-world deployment, additional validation is required for access control, district isolation, notification reliability, data governance and clinical safety.</sub>

---

## 🔮 Future Roadmap

### Phase 1 — Prototype ✅

- [x] Emergency-specific routing
- [x] Hospital readiness reporting
- [x] Voice-assisted check-in
- [x] Primary and backup coordination
- [x] Ambulance assignment workflow
- [x] District reporting
- [x] Financial scenario calculator
- [x] Hindi and English support
- [x] Stakeholder interview
- [x] Automated backend testing

### Phase 2 — Field Readiness

- [ ] Isolated judge and demonstration sessions
- [ ] Complete role and district access verification
- [ ] Locked-device notification validation
- [ ] Multi-hospital supervised pilot
- [ ] Independent specialist validation
- [ ] Low-connectivity reliability testing

### Phase 3 — Healthcare Ecosystem Integration

- [ ] ABDM Health Facility Registry
- [ ] Authorised 108 ambulance integration
- [ ] e-RaktKosh blood availability integration
- [ ] Live GPS-based travel estimates
- [ ] Additional regional languages
- [ ] Verified external alert delivery

---

## 👥 Team InnoVerse

| Team Member | Responsibility |
|---|---|
| **Manas Girdhar** | Team Lead |
| **Sahil Bishnoi** | App & Backend Development |

**Clinical contribution:** **Moulvi Gufran** — emergency readiness checklists and clinical workflow inputs.

**Special acknowledgement:** We sincerely thank **K. Bharathamma** for sharing her frontline healthcare experience and reviewing our prototype.

---

## 📞 Contact

**Team InnoVerse** · 📧 girdharmanas89@gmail.com · 🏆 iQOO Builders Cup · 🏥 HealthTech Track

---

<div align="center">

### *No mother should be referred twice because nobody knew which hospital was ready.*

**Matri-Kavach** — building a future where every referral begins with readiness.

Made with ❤️ by Team InnoVerse

</div>
