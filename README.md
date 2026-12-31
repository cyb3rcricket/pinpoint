# Pinpoint

**A local-first, privacy-first transfeminine HRT injection tracker built with Flutter.**

Pinpoint helps you log injectable estradiol doses, visualize estimated serum estradiol levels over time, track vial usage, and rotate injection sites—entirely on your own device, with no accounts, servers, analytics, or telemetry.

> **Status:** Early active development (Phase 3.5 merged on `main`). Core pharmacokinetic modeling, local SQLite storage, dashboard charts, shot logging, history, regimen/vial management, and Stealth Mode are working; Labs overlay, daily check-ins, in-app backup UI, reminders, and biometric lock are planned for Phase 4.

---

## Screenshots

<!-- Replace the placeholder paths below with real captures under docs/screenshots/ as you take them -->

| Dashboard (Light) | Dashboard (Dark) | Stealth Mode | Quick Shot Logger |
| :---: | :---: | :---: | :---: |
| ![Dashboard Light Placeholder](docs/screenshots/dashboard-light.png) | ![Dashboard Dark Placeholder](docs/screenshots/dashboard-dark.png) | ![Stealth Mode Placeholder](docs/screenshots/stealth-mode.png) | ![Quick Shot Logger Placeholder](docs/screenshots/log-shot.png) |

---

## Features

### Available Now

* **Three-Compartment Estradiol PK Engine (`lib/core/pk/`)**
  * Pure-Dart implementation (no Flutter or storage imports) of the three-compartment (`v3c`) pharmacokinetic model used by the Transfem Science Injectable Estradiol Simulator.
  * Supports **Estradiol Benzoate (EB)**, **Estradiol Valerate (EV)**, **Estradiol Cypionate in oil (EC oil, default)**, **Estradiol Cypionate in suspension (EC suspension)**, **Estradiol Enanthate (EEn)**, and **Estradiol Undecylate (EUn)**.
  * Uses **linear superposition** across your actual timestamped injection history (plus an optional baseline E2 value), handling early doses, late doses, dose changes, and ester switches naturally.
  * Includes closed-form steady-state calculations (with numerical stability guards for stiff rate constants and close roots) and UTC microsecond timestamp math so curves stay consistent across daylight saving transitions.
  * Pure-Dart unit conversions between **`pg/mL` ↔ `pmol/L`** (17β-estradiol molecular weight `272.38 g/mol`), **`mg` ↔ `mL` ↔ `mg/mL`**, and **U-100 insulin syringe units**.
* **Interactive Dashboard & Projection Curve**
  * Hero summary showing estimated current estradiol level, trend indicator (rising, peaking, steady, or tapering using relative slope + crest checks), countdown to the next scheduled shot, and last injection site.
  * Interactive `fl_chart` curve with **`7D`**, **`14D`**, **`30D`**, and **`90D`** range chips, a solid gradient curve for logged history, a dashed projected curve from virtual upcoming doses, a vertical `Now` marker, and touch-scrubbing tooltips.
  * Handles overdue shots, future-only logged shots, and an empty-history steady-state preview before your first logged dose.
  * Active vial card displaying estimated remaining volume (`mL`) calculated from logged draws.
* **Quick Shot Logger & Site Rotation**
  * Fast bottom-sheet logger pre-filled with your default ester, dose, active vial, and suggested next site.
  * Live bidirectional **`mg` ↔ `mL` ↔ `U-100` units** dose calculator.
  * Custom-painted visual **IM / SubQ injection site picker** that highlights your previous site and recommends the opposite side around the rotation ring (vastus lateralis / ventrogluteal + manual deltoid for IM; abdomen / thigh / glute for SubQ).
  * Preserves linked archived vials when editing older injections so historical draw concentrations stay accurate.
* **History, Regimen & Vials**
  * Chronological shot log with tap-to-edit and confirmation-gated swipe-to-delete.
  * Modular regimen settings (`AppearancePrivacyCard`, `TargetRegimenCard`, `VialInventoryCard`) for display units (`pg/mL` or `pmol/L`), default ester/dose/interval/route/baseline, Stealth Mode, and active/archived vial management.
  * Calm Material 3 light and dark themes with tabular numerals and an adaptive layout (bottom navigation bar on mobile, navigation rail on wider screens).
* **Stealth Mode**
  * Optional toggle that routes UI copy, units, route names, and dialogs through neutral labels (`StealthCopy`) and replaces the anatomical site diagram with a neutral **`Zone L1`–`Zone R3`** grid.
* **Local Persistence & Backup Foundation**
  * Stored locally in SQLite via **Drift** (`PRAGMA foreign_keys = ON`) with tables for `vials`, `injections`, `lab_results`, `check_ins`, and `regimen_settings`.
  * Historical injections snapshot `ester` and `doseMg` directly (`ON DELETE SET NULL` on `vialId`), so editing or deleting a vial never alters past curve history.
  * Uses a 365-day lookback window so short chart views never clip residual depot tails from long-acting esters.
  * Versioned JSON export/import engine (`BackupService`, `schemaVersion: 1`) with in-memory pre-flight validation (including app identifier, bounds, and foreign-key checks) and atomic transaction restore *(in-app file picker UI coming in Phase 4)*.

---

## Privacy & Offline Architecture

Pinpoint is built so your health data never leaves your device unless you explicitly export a backup file yourself:

* **No backend, accounts, cloud sync, analytics, crash reporting, or telemetry.**
* **No HTTP client dependencies** in `pubspec.yaml` or `lib/`.
* **Release network permissions removed:**
  * Android release manifest (`android/app/src/main/AndroidManifest.xml`) declares no `INTERNET` permission *(debug/profile manifests retain it strictly for Flutter hot reload and DevTools)*.
  * macOS `Release.entitlements` enables app sandboxing without `com.apple.security.network.client`.
  * iOS `Info.plist` contains no ATS exceptions or external URL schemes.

---

## Platform Support & Testing Status

Flutter platform folders exist for Android, iOS, macOS, Linux, Windows, and Web, and this table will be updated as each platform is actively built and tested:

| Platform | Status | Notes |
| :--- | :--- | :--- |
| **macOS** | 🚧 In progress | Primary desktop dev/preview target; deployment target set to macOS 12.0. Visual testing ongoing. |
| **Android** | ⏳ Pending test | `MainActivity` updated to `FlutterFragmentActivity` for upcoming biometric lock; release manifest has no `INTERNET` permission. Needs device/APK verification (plus desugaring in Phase 4). |
| **iOS** | ⏳ Untested | Template configured cleanly; requires Xcode signing (free Apple signing expires every 7 days; Apple Developer Program is needed for persistent installs). |
| **Linux** | ⏳ Untested | Default Flutter template folder present. |
| **Windows** | ⏳ Untested | Default Flutter template folder present. |
| **Web** | ⏳ Untested | Default Flutter template folder present. |

---

## Roadmap / Planned

### Phase 4 — Labs, Check-Ins, Backups, Reminders & Lock

* **Drift Schema `v1` → `v2` Migration:** Snapshot-tested migration adding persisted `themeMode`, `remindersEnabled`, and `reminderMinutesFromMidnight`, plus `v1`-to-`v2` JSON backup import compatibility.
* **Labs Tab & Bloodwork Overlay:** Dedicated tab to log, edit, and delete estradiol (`pg/mL` / `pmol/L`) and optional testosterone (`ng/dL`) lab results with a trough-draw toggle, signed `Actual vs. Model` percentage delta, and filled/outlined lab markers plotted directly on the Dashboard curve.
* **Daily Check-Ins:** Compact Dashboard card and bottom sheet for mood (1–5), energy (1–5), symptom tags, and notes, paired with a `Shots` / `Check-Ins` segmented toggle in History.
* **In-App JSON Backup & Restore UI:** Export and import JSON backups via the OS file picker with a pre-restore confirmation dialog showing validated record counts.
* **Offline Local Reminders:** Scheduled next-shot local notifications (`flutter_local_notifications` + `timezone`) that automatically update when shots or regimen settings change and use neutral text when Stealth Mode is enabled.
* **Optional Biometric App Lock:** Device-local lock gate (`local_auth` + `flutter_secure_storage`) with a blurred privacy curtain on backgrounding (lock preference stays device-local and is excluded from JSON backups so restoring elsewhere won't lock you out).

### Longer-Term Ideas

* Custom app icon, splash screen, and release branding.
* Prebuilt GitHub Release binaries/APKs once target platforms are verified.
* Optional database encryption at rest (e.g., SQLCipher) evaluated against native build complexity.
* Evaluating optional lab-based curve calibration scaling vs. keeping curves strictly unscaled with bloodwork overlaid.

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

## Developer Setup & Contributing

> Developer setup, build commands, and contribution guidelines are **coming soon**.

Automated tests currently cover the pure-Dart PK engine, projection helper, unit converters, Drift repositories, backup validation, view model logic, and core UI flows.

---

## License

Pinpoint is licensed under the **Mozilla Public License 2.0 (MPL-2.0)** — see the [`LICENSE`](LICENSE) file for the full text.

In short: you are free to use, modify, and redistribute this project. If you change and distribute existing MPL-covered source files, those modified files stay under the MPL-2.0 with source made available.