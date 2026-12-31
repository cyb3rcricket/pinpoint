# AGENTS.md — Pinpoint Architecture & Engineering Guidelines

Pinpoint (`fun.tommi.pinpoint`) is a privacy-first, local-first Flutter application for personal transfeminine HRT injection tracking and estimated estradiol (E2) pharmacokinetic visualization, inspired by Shotsy's clean Material 3 UI.

---

## 1. Non-Negotiable Privacy & Offline Rules

1. **Zero Backend & Zero Telemetry:** No remote servers, cloud sync SDKs, analytics, crash reporting, feature-flag endpoints, or third-party trackers may ever be added.
2. **Zero Release Network Permissions:**
   - `android/app/src/main/AndroidManifest.xml` **must never** declare `android.permission.INTERNET`.
   - Leave `android/app/src/debug/AndroidManifest.xml` and `android/app/src/profile/AndroidManifest.xml` intact so Flutter hot reload and DevTools continue to work during local development.
   - `macos/Runner/Release.entitlements` **must never** declare `com.apple.security.network.client`.
3. **100% On-Device Data Ownership:** All user health records (injections, vials, regimens, blood lab results) remain exclusively on-device, with user-initiated, schema-versioned JSON export and import for backups and device migration.

---

## 2. Tech Stack & Phased Roadmap

- **Framework:** Flutter (Dart 3, strict static typing enabled).
- **Charts:** `fl_chart` (Material 3 estimated hormone curve + lab result scatter overlay).
- **Local Persistence (Phase 2):** Standardize on **`drift` (SQLite) + `flutter_secure_storage`**.
  - Use `drift` for type-safe relational tables, time-range queries, and deterministic schema migrations across injections, vials, regimens, and lab results.
  - Keep Phase 2 lightweight; full-database encryption via SQLCipher (`sqlcipher_flutter_libs`) is reserved as an optional future hardening pass.
- **App Lock & Notifications (Phase 3+):** `local_auth` for optional biometric/PIN app lock and `flutter_local_notifications` for strictly local scheduled shot reminders.
- **Testing:** `flutter_test` for pure-Dart unit tests, repository tests, and widget tests.

---

## 3. Clean Folder Structure & Layer Boundaries

```text
lib/
├── main.dart                     # App entrypoint & Material 3 root configuration
├── core/
│   ├── pk/                       # Pure-Dart pharmacokinetic math & unit conversions
│   │   ├── pk_model.dart         # 3-compartment v3c engine, esters, superposition, steady state
│   │   └── unit_converters.dart  # pg/mL <-> pmol/L and mg/mL <-> mL <-> mg (+ U-100 units)
│   ├── theme/                    # [Phase 3] Material 3 color schemes & typography
│   └── security/                 # [Phase 3] local_auth & flutter_secure_storage wrappers
├── data/                         # [Phase 2] Drift SQLite database, repositories, JSON export/import
├── features/
│   ├── dashboard/                # [Phase 3] Estimated E2 curve, current level, next-shot summary
│   ├── log_shot/                 # [Phase 3] Injection logging, vial draw calculator, site rotation
│   └── labs/                     # [Phase 3] Blood test logging & curve comparison overlay
test/
└── core/
    └── pk/                       # Unit tests mirroring lib/core/pk/
```

### Layering Invariants
- **`lib/core/pk/` is Pure Dart:** Files under `lib/core/pk/` must **never** import `package:flutter/...`, `drift`, or platform plugins. All PK calculations must remain deterministic, pure functions of immutable inputs.
- **Separation of Concerns:** UI widgets under `lib/features/*` render immutable state from ViewModels (`ChangeNotifier` / `Listenable`) and must not execute raw SQL or inline PK differential math.
- **UTC Time Arithmetic:** Always compute elapsed time between timestamps in UTC microseconds (`target.toUtc().difference(origin.toUtc()).inMicroseconds / Duration.microsecondsPerDay`) so Daylight Saving Time clock shifts never skew curve intervals.

---

## 4. Pharmacokinetic Model Invariants

- **Model:** Three-compartment analytical model (`v3c`) from the Transfem Science Injectable Estradiol Simulator, fitted to clinical meta-analysis data normalized to a `5.0 mg` reference dose (`fitDoseMg = 5.0`), with 17β-estradiol molar mass `272.38 g/mol`.
- **Supported Esters (`EstradiolEster`):**
  - `eb` — Estradiol benzoate (oil)
  - `ev` — Estradiol valerate (oil)
  - `ecOil` — Estradiol cypionate (oil; primary EC default)
  - `ecSuspension` — Estradiol cypionate (aqueous microcrystalline suspension)
  - `een` — Estradiol enanthate (oil)
  - `eun` — Estradiol undecylate (oil)
- **Linear Superposition:** Total estimated serum E2 at time $t$ equals `baselinePgMl` plus the sum of single-dose contributions for all injections strictly preceding $t$.
- **Exact Steady-State Mean:** `SteadyStateSummary.averagePgMl` must use the closed-form analytical integral:
  `baselinePgMl + (doseMg / 5.0) * (D / k3) / intervalDays`.
- **Clinical Disclaimer:** Always present estimated curves as population-average pharmacokinetic estimates for informational/educational tracking—never as medical advice or a substitute for blood laboratory testing.

---

## 5. Development & Verification Workflow

Before considering any task complete, run both checks from the repository root and ensure zero warnings or failures:

```sh
flutter analyze
flutter test
```

- **License Header:** Start every new hand-written `.dart` file under `lib/` and `test/` (skip generated `*.g.dart` files) with the 5-line `SPDX-License-Identifier: MPL-2.0` MPL-2.0 header followed by a blank line.
