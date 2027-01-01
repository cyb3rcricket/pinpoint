# Pinpoint

[![CI](https://github.com/cyb3rcricket/pinpoint/actions/workflows/ci.yml/badge.svg)](https://github.com/cyb3rcricket/pinpoint/actions/workflows/ci.yml)
[![License: MPL 2.0](https://img.shields.io/badge/License-MPL_2.0-brightgreen.svg)](LICENSE)

**A local-first, privacy-first transfeminine HRT injection tracker built with Flutter.**

Pinpoint helps you log injectable estradiol doses, visualize estimated serum estradiol levels over time, overlay real bloodwork labs against the model, track daily check-ins and vial usage, and rotate injection sites—entirely on your own device, with no accounts, servers, analytics, or telemetry.

---

## Screenshots

| Dashboard (Dark) | Dashboard (Light) | Quick Shot Logger |
| :---: | :---: | :---: |
| ![Dashboard Dark](docs/screenshots/dashboard-dark.png) | ![Dashboard Light](docs/screenshots/dashboard-light.png) | ![Quick Shot Logger](docs/screenshots/log-shot.png) |

| Blood Labs & Model Delta | Stealth Mode |
| :---: | :---: |
| ![Labs Screen](docs/screenshots/labs.png) | ![Stealth Mode](docs/screenshots/stealth-mode.png) |

---

## Features

### Available Now

* **Three-Compartment Estradiol PK Engine (`lib/core/pk/`)**
  * Pure-Dart implementation (zero Flutter or database imports) of the three-compartment (`v3c`) pharmacokinetic model used by the Transfem Science Injectable Estradiol Simulator.
  * Supports **Estradiol Benzoate (EB)**, **Estradiol Valerate (EV)**, **Estradiol Cypionate in oil (EC oil, default)**, **Estradiol Cypionate in suspension (EC suspension)**, **Estradiol Enanthate (EEn)**, and **Estradiol Undecylate (EUn)**.
  * Uses **linear superposition** across your actual timestamped injection history (plus an optional endogenous baseline E2 value), handling early doses, late doses, dose changes, and ester switches naturally.
  * Includes closed-form steady-state math (with numerical stability guards for stiff rate constants and close roots) and UTC microsecond timestamp calculations so curves stay consistent across daylight saving transitions.
  * Pure-Dart unit conversions between **`pg/mL` ↔ `pmol/L`** (17β-estradiol molecular weight `272.38 g/mol`), **`mg` ↔ `mL` ↔ `mg/mL`**, and **U-100 insulin syringe units**.
* **Interactive Dashboard & Projection Curve**
  * Hero summary showing estimated current estradiol level, trend indicator (`Rising`, `Near peak`, `Steady`, or `Tapering`), countdown to the next scheduled shot, and last injection site.
  * Interactive `fl_chart` curve with **`7D`**, **`14D`**, **`30D`**, and **`90D`** range chips, a solid gradient curve for logged history, a dashed projected curve from virtual upcoming doses, a vertical `Now` marker, bloodwork scatter dots, and touch-scrubbing tooltips.
  * Active vial card displaying estimated remaining volume (`mL`) calculated from logged draws, plus a compact **Today's Check-In** card.
* **Blood Labs Tab & Chart Overlay**
  * Log, edit, and delete estradiol (`pg/mL` or `pmol/L`, stored canonically in `pg/mL`) and optional testosterone (`ng/dL`) lab results with a trough-draw toggle and notes.
  * Computes the signed **`Actual vs. Model`** percentage delta at the exact draw timestamp using a 365-day lookback window.
  * Overlays in-window bloodwork directly onto the Dashboard curve (**filled markers** for trough draws, **hollow outlined markers** for non-trough draws) with automatic Y-axis scaling.
* **Quick Shot Logger & Visual Site Rotation**
  * Fast bottom-sheet logger pre-filled with your active vial / default ester, default dose, preferred route, and suggested next site.
  * Live bidirectional **`mg` ↔ `mL` ↔ `U-100` units** syringe converter.
  * Custom-painted continuous **SubQ** and **IM** injection site silhouettes highlighting your previous site and recommending the opposite side around the rotation ring, while preserving linked archived vials when editing older entries.
* **Daily Check-Ins & Unified History**
  * Quick modal check-in for daily mood (1–5), energy (1–5), curated or custom symptom tags, and notes.
  * Unified **History** tab with a **`Shots` / `Check-Ins`** segmented toggle, tap-to-edit, and confirmation-gated deletion.
* **Stealth Mode**
  * One-tap privacy toggle that routes UI copy, ester codes (`Formula A`–`F`), units, route names (`Type A` / `Type B`), notifications, and dialogs through discreet neutral labels (`StealthCopy`), replacing the anatomical diagram with a neutral **`Zone L1`–`Zone R3`** grid.
* **Local Persistence, Atomic JSON Backups, Reminders & App Lock**
  * Local SQLite storage via **Drift** (`schemaVersion: 2` with `PRAGMA foreign_keys = ON` and `SchemaVerifier`-tested `v1 → v2` migrations). Historical injections snapshot `ester` and `doseMg` directly (`ON DELETE SET NULL` on `vialId`) so editing or deleting a vial never alters past curve history.
  * **In-App JSON Backup & Restore** via OS file picker (`BackupService`, `schemaVersion: 2` with backward-compatible `v1` import, strict pre-flight bounds/FK validation, record-count confirmation dialog, and atomic transaction restore).
  * **Offline Local Reminders** (`flutter_local_notifications` + `timezone`) that automatically reschedule when shots, regimen settings, or Stealth Mode change—using strictly neutral notification copy when Stealth Mode is enabled.
  * **Optional Biometric / Passcode App Lock** (`local_auth` + `flutter_secure_storage`) with a blurred privacy curtain, semantics/focus isolation while locked, and device-local lock state excluded from JSON backups so restoring onto another device never locks you out.
  * Persisted **System / Light / Dark** Material 3 theme preference and adaptive layout (bottom navigation bar on mobile, navigation rail on wider desktop windows).

---

## Privacy & Offline Architecture

Pinpoint is built so your health data never leaves your device unless you explicitly export a backup file yourself:

* **No backend, accounts, cloud sync, analytics, crash reporting, or telemetry.**
* **No HTTP client dependencies** in `pubspec.yaml` or `lib/`.
* **Release network permissions removed (and enforced in CI):**
  * Android release manifest (`android/app/src/main/AndroidManifest.xml`) declares zero `INTERNET` permissions *(debug/profile manifests retain it strictly for Flutter hot reload and DevTools)*.
  * macOS `Release.entitlements` enables app sandboxing and user-selected file read/write without `com.apple.security.network.client`.
  * iOS `Info.plist` contains `NSFaceIDUsageDescription` with zero ATS exceptions or external URL schemes.

---

## Platform Support & Testing Status

| Platform | Status | Notes |
| :--- | :--- | :--- |
| **macOS** | ✅ Tested & verified | Built and visually verified on macOS (deployment target macOS 12.0); desktop-safe guards around mobile-only notification/biometric APIs. |
| **Android** | ✅ APK build-verified (CI) | Debug and release APKs verified in GitHub Actions (`AGP 9.1.0`, `compileSdk 37`, `minSdk 24`, core library desugaring `2.1.4`, `FlutterFragmentActivity`, zero `INTERNET` permission). Pending physical device smoke test for biometrics & notifications. |
| **iOS** | ⏳ Untested | `Info.plist` configured (`NSFaceIDUsageDescription`); requires Xcode signing (free Apple signing expires every 7 days; Apple Developer Program is needed for persistent installs). |
| **Linux** | ⏳ Untested | Default Flutter template folder present. |
| **Windows** | ⏳ Untested | Default Flutter template folder present. |
| **Web** | ⏳ Untested | Default Flutter template folder present (local-first SQLite/biometrics target native platforms). |

---

## Roadmap / Future Ideas

* **v1.0 Release Polish:** Prebuilt GitHub Release APKs / macOS builds.
* **Physical Mobile Testing:** On-device Android/iOS verification for biometric unlock prompts and scheduled shot notifications.
* **Optional Personal Curve Calibration:** Evaluating an opt-in toggle to gently scale projected curves using logged trough lab-to-model ratios (while always keeping the unscaled population curve available).
* **Optional At-Rest SQLite Encryption:** Evaluating SQLCipher against native build complexity and backup ergonomics.

---

## Developer Setup & Contributing

### Prerequisites
* **Flutter `3.44.9`** (Dart `3.12.2` — pinned in `.github/workflows/ci.yml`)
* Xcode (for macOS / iOS builds) or Android SDK with Java 17 (for local Android builds)

### Quick Start
```bash
git clone https://github.com/cyb3rcricket/pinpoint.git
cd pinpoint
flutter pub get
flutter run -d macos
```

### Code Generation & Verification
If you modify Drift tables or schema migrations, regenerate the database code with:

```bash
dart run build_runner build
```

Before opening a PR, run the same checks enforced in CI (`.github/workflows/ci.yml`):

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test
```

To regenerate the README screenshots from an in-memory demo database:

```bash
flutter test --update-goldens test/docs/screenshots_test.dart
```

---

## Medical & Modeling Disclaimer

Pinpoint is an informational logging and visualization tool—**it is not medical advice, a diagnosis tool, or a dosing prescriber.**

* Estimated curves are **pharmacokinetic simulations** fitted to published study data, where data quality and sample sizes vary across esters and formulations.
* Curves reflect **population averages**; real-world absorption, metabolism, injection technique, and peak/trough levels vary substantially from person to person.
* Do not make hormone regimen changes solely from simulated curves. Confirm your actual levels with blood tests and discuss dosing decisions with a qualified healthcare provider.

---

## Scientific Credit & References

Pinpoint's pharmacokinetic engine is built around the open mathematical modeling and published work from **Transfeminine Science**:

* [Injectable Estradiol Simulator](https://transfemscience.org/misc/injectable-e2-simulator/) — Original interactive web simulator by Aly
* [Injectable Estradiol Simulator Advanced](https://transfemscience.org/misc/injectable-e2-simulator-advanced/) — Extended simulator version by Luna (built from Aly's original simulator)
* [An Interactive Web Simulator for Estradiol Levels with Injectable Estradiol Esters](https://transfemscience.org/articles/injectable-e2-simulator-release/) — Release overview and credits, including Violet's derivation of the three-compartment PK model
* [An Informal Meta-Analysis of Estradiol Curves with Injectable Estradiol Preparations](https://transfemscience.org/articles/injectable-e2-meta-analysis/) — Literature compilation, fitting methodology, and model parameters by Aly

---

## License

Pinpoint is licensed under the **Mozilla Public License 2.0 (MPL-2.0)**.

In short: you are free to use, modify, and redistribute this project. If you change and distribute existing MPL-covered source files, those modified files stay under the MPL-2.0 with source made available.
