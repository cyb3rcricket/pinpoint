// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/models/administration_route.dart';
import 'package:pinpoint/data/models/injection_site.dart';
import 'package:pinpoint/data/repositories/check_in_repository.dart';
import 'package:pinpoint/data/repositories/injection_repository.dart';
import 'package:pinpoint/data/repositories/lab_result_repository.dart';
import 'package:pinpoint/data/repositories/settings_repository.dart';
import 'package:pinpoint/data/repositories/vial_repository.dart';

void main() {
  late AppDatabase db;
  late VialRepository vialRepo;
  late InjectionRepository injectionRepo;
  late LabResultRepository labRepo;
  late CheckInRepository checkInRepo;
  late SettingsRepository settingsRepo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    vialRepo = VialRepository(db);
    injectionRepo = InjectionRepository(db);
    labRepo = LabResultRepository(db);
    checkInRepo = CheckInRepository(db);
    settingsRepo = SettingsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('SettingsRepository — Singleton regimen_settings (id = 1)', () {
    test('seeds default singleton row on open and streams updates', () async {
      final initial = await settingsRepo.watchSettings().first;
      expect(initial.id, equals(1));
      expect(initial.displayUnit, equals(ConcentrationUnit.pgMl));
      expect(initial.defaultEster, equals(EstradiolEster.een));
      expect(initial.defaultDoseMg, equals(5.0));
      expect(initial.intervalDays, equals(7.0));
      expect(initial.baselinePgMl, equals(0.0));
      expect(initial.preferredRoute, equals(AdministrationRoute.subq));
      expect(initial.stealthMode, isFalse);

      await settingsRepo.updateSettings(
        displayUnit: ConcentrationUnit.pmolL,
        defaultEster: EstradiolEster.ev,
        defaultDoseMg: 4.0,
        intervalDays: 5.0,
        baselinePgMl: 18.0,
        preferredRoute: AdministrationRoute.im,
        stealthMode: true,
      );

      final updated = await settingsRepo.watchSettings().first;
      expect(updated.id, equals(1));
      expect(updated.displayUnit, equals(ConcentrationUnit.pmolL));
      expect(updated.defaultEster, equals(EstradiolEster.ev));
      expect(updated.defaultDoseMg, equals(4.0));
      expect(updated.intervalDays, equals(5.0));
      expect(updated.baselinePgMl, equals(18.0));
      expect(updated.preferredRoute, equals(AdministrationRoute.im));
      expect(updated.stealthMode, isTrue);
    });
  });

  group(
    'VialRepository — Active vials, drawn volume, and ON DELETE SET NULL',
    () {
      test(
        'tracks active vials, watchDrawnVolumeForVial, and watchVialsWithUsage',
        () async {
          final activeVialId = await vialRepo.createVial(
            label: 'EEn 40 mg/mL #1',
            ester: EstradiolEster.een,
            concentrationMgPerMl: 40.0,
            totalVolumeMl: 5.0,
            openedAt: DateTime.utc(2026, 1, 1),
          );
          final archivedVialId = await vialRepo.createVial(
            label: 'Old EV 20 mg/mL',
            ester: EstradiolEster.ev,
            concentrationMgPerMl: 20.0,
            isActive: false,
          );

          final activeList = await vialRepo.watchActiveVials().first;
          expect(activeList.map((v) => v.id), equals([activeVialId]));
          expect(archivedVialId, isNot(equals(activeVialId)));

          // Before any injections, drawn volume is 0.0 mL.
          expect(
            await vialRepo.watchDrawnVolumeForVial(activeVialId).first,
            equals(0.0),
          );

          final t0 = DateTime.utc(2026, 1, 1, 9, 0);
          await injectionRepo.logInjection(
            timestamp: t0,
            ester: EstradiolEster.een,
            doseMg: 5.0,
            drawnMl: 0.125,
            vialId: activeVialId,
            route: AdministrationRoute.subq,
          );
          await injectionRepo.logInjection(
            timestamp: t0.add(const Duration(days: 7)),
            ester: EstradiolEster.een,
            doseMg: 5.0,
            drawnMl: 0.125,
            vialId: activeVialId,
            route: AdministrationRoute.subq,
          );
          // Historical shot linked to vial without drawnMl recorded.
          await injectionRepo.logInjection(
            timestamp: t0.add(const Duration(days: 14)),
            ester: EstradiolEster.een,
            doseMg: 5.0,
            vialId: activeVialId,
            route: AdministrationRoute.subq,
          );

          final drawn = await vialRepo
              .watchDrawnVolumeForVial(activeVialId)
              .first;
          expect(drawn, closeTo(0.25, 1e-12));

          final usageList = await vialRepo.watchVialsWithUsage().first;
          expect(usageList.length, equals(1));
          expect(usageList.single.vial.id, equals(activeVialId));
          expect(usageList.single.totalDrawnMl, closeTo(0.25, 1e-12));
          expect(usageList.single.injectionCount, equals(3));
          expect(usageList.single.estimatedRemainingMl, closeTo(4.75, 1e-12));
        },
      );

      test(
        'editing or deleting a vial never mutates historical injection curve (ON DELETE SET NULL)',
        () async {
          final vialId = await vialRepo.createVial(
            label: 'Compounded EEn 40 mg/mL',
            ester: EstradiolEster.een,
            concentrationMgPerMl: 40.0,
            totalVolumeMl: 10.0,
          );

          final shotTime = DateTime.utc(2026, 4, 1, 8, 0);
          final queryTime = shotTime.add(const Duration(days: 4));

          final injectionId = await injectionRepo.logInjection(
            timestamp: shotTime,
            ester: EstradiolEster.een,
            doseMg: 5.0,
            drawnMl: 0.125,
            vialId: vialId,
            route: AdministrationRoute.subq,
            injectionSite: InjectionSite.leftAbdomen,
          );

          final levelBefore = await injectionRepo.estimateConcentrationAt(
            queryTime,
          );
          expect(levelBefore, greaterThan(100.0));

          // Mutate the vial to a completely different ester and concentration.
          final storedVial = (await vialRepo.getVialById(vialId))!;
          await vialRepo.updateVial(
            storedVial.copyWith(
              ester: EstradiolEster.eb,
              concentrationMgPerMl: 10.0,
            ),
          );

          final levelAfterEdit = await injectionRepo.estimateConcentrationAt(
            queryTime,
          );
          expect(levelAfterEdit, equals(levelBefore));

          // Delete the vial completely — FK must set vialId to NULL without
          // deleting the injection or changing its snapshotted ester/doseMg.
          await vialRepo.deleteVial(vialId);

          final survivingInjection = await injectionRepo.getInjectionById(
            injectionId,
          );
          expect(survivingInjection, isNotNull);
          expect(survivingInjection!.vialId, isNull);
          expect(survivingInjection.ester, equals(EstradiolEster.een));
          expect(survivingInjection.doseMg, equals(5.0));

          final levelAfterDelete = await injectionRepo.estimateConcentrationAt(
            queryTime,
          );
          expect(levelAfterDelete, equals(levelBefore));
        },
      );
    },
  );

  group('InjectionRepository — Streams, PK lookback bridge, and site rotation', () {
    test(
      'bridges DB rows + settings baseline into PkModel and preserves pre-window depot tails',
      () async {
        await settingsRepo.updateSettings(baselinePgMl: 15.0);

        final t0 = DateTime.utc(2026, 2, 1, 10, 0); // Pre-window shot
        final t1 = DateTime.utc(2026, 2, 8, 10, 0); // Inside window
        final windowStart = DateTime.utc(2026, 2, 7, 0, 0);
        final windowEnd = DateTime.utc(2026, 2, 14, 0, 0);

        await injectionRepo.logInjection(
          timestamp: t0,
          ester: EstradiolEster.een,
          doseMg: 5.0,
          route: AdministrationRoute.subq,
        );
        await injectionRepo.logInjection(
          timestamp: t1,
          ester: EstradiolEster.ev,
          doseMg: 4.0,
          route: AdministrationRoute.subq,
        );

        // Strict range query [windowStart, windowEnd] sees only t1.
        final strictRange = await injectionRepo
            .watchInjectionsInRange(start: windowStart, end: windowEnd)
            .first;
        expect(strictRange.length, equals(1));
        expect(strictRange.single.ester, equals(EstradiolEster.ev));

        // PK window query includes lookback and sees both t0 and t1.
        final pkEvents = await injectionRepo
            .watchInjectionEventsForPkWindow(
              windowStart: windowStart,
              windowEnd: windowEnd,
            )
            .first;
        expect(pkEvents.length, equals(2));

        final latest = await injectionRepo.watchLatestInjection().first;
        expect(latest, isNotNull);
        expect(latest!.timestampUtc, equals(t1));

        final evalTime = DateTime.utc(2026, 2, 10, 10, 0);
        final fromRepo = await injectionRepo.estimateConcentrationAt(evalTime);
        final directPk = PkModel.concentrationAt(
          injections: pkEvents,
          at: evalTime,
          baselinePgMl: 15.0,
        );
        expect(fromRepo, closeTo(directPk, 1e-11));

        final sampled = await injectionRepo.sampleStoredCurve(
          start: windowStart,
          end: windowEnd,
          step: const Duration(days: 1),
        );
        expect(sampled.length, equals(8)); // Days 0..7 inclusive
        expect(
          sampled.first.concentrationPgMl,
          closeTo(
            PkModel.concentrationAt(
              injections: pkEvents,
              at: windowStart,
              baselinePgMl: 15.0,
            ),
            1e-11,
          ),
        );
      },
    );

    test(
      'suggests next injection site across SubQ, IM, deltoids, null backfills, and route changes',
      () async {
        // Empty history defaults to first site of preferredRoute (SubQ -> leftAbdomen).
        expect(
          await injectionRepo.suggestNextInjectionSite(),
          equals(InjectionSite.leftAbdomen),
        );

        // Verify full SubQ cycle rotation.
        const subqRing = SiteRotationHelper.defaultSubqCycle;
        for (var i = 0; i < subqRing.length; i++) {
          final expectedNext = subqRing[(i + 1) % subqRing.length];
          expect(
            SiteRotationHelper.suggestNextSite(
              preferredRoute: AdministrationRoute.subq,
              lastSite: subqRing[i],
            ),
            equals(expectedNext),
          );
        }

        // Verify full IM cycle rotation and manual deltoid pairing.
        expect(
          SiteRotationHelper.suggestNextSite(
            preferredRoute: AdministrationRoute.im,
            lastSite: InjectionSite.rightVentrogluteal,
          ),
          equals(InjectionSite.leftVastusLateralis),
        );
        expect(
          SiteRotationHelper.suggestNextSite(
            preferredRoute: AdministrationRoute.im,
            lastSite: InjectionSite.leftDeltoid,
          ),
          equals(InjectionSite.rightDeltoid),
        );

        // Log a sited SubQ injection on the LEFT, followed by a later backfilled
        // injection with `injectionSite: null`.
        await injectionRepo.logInjection(
          timestamp: DateTime.utc(2026, 5, 1, 9, 0),
          ester: EstradiolEster.een,
          doseMg: 5.0,
          route: AdministrationRoute.subq,
          injectionSite: InjectionSite.leftAbdomen,
        );
        await injectionRepo.logInjection(
          timestamp: DateTime.utc(2026, 5, 8, 9, 0),
          ester: EstradiolEster.een,
          doseMg: 5.0,
          route: AdministrationRoute.subq,
        );

        // Should advance from the last *sited* shot (`leftAbdomen` -> `rightAbdomen`).
        expect(
          await injectionRepo.suggestNextInjectionSite(),
          equals(InjectionSite.rightAbdomen),
        );

        // If user switches preferredRoute to IM after a Left site, next IM site
        // alternates to the Right (`rightVastusLateralis`).
        await settingsRepo.updateSettings(
          preferredRoute: AdministrationRoute.im,
        );
        expect(
          await injectionRepo.suggestNextInjectionSite(),
          equals(InjectionSite.rightVastusLateralis),
        );
      },
    );
  });

  group('LabResultRepository & CheckInRepository', () {
    test('filters lab results in date range chronologically', () async {
      await labRepo.logLabResult(
        drawnAt: DateTime.utc(2026, 1, 10, 8, 0),
        estradiolPgMl: 180.0,
      );
      await labRepo.logLabResult(
        drawnAt: DateTime.utc(2026, 2, 15, 8, 30),
        estradiolPgMl: 295.4,
        testosteroneNgDl: 18.2,
        isTroughDraw: true,
        notes: 'LC-MS/MS trough',
      );
      await labRepo.logLabResult(
        drawnAt: DateTime.utc(2026, 4, 1, 9, 0),
        estradiolPgMl: 310.0,
      );

      final febLabs = await labRepo
          .watchLabResultsInRange(
            start: DateTime.utc(2026, 2, 1),
            end: DateTime.utc(2026, 3, 1),
          )
          .first;

      expect(febLabs.length, equals(1));
      expect(febLabs.single.estradiolPgMl, closeTo(295.4, 1e-9));
      expect(febLabs.single.testosteroneNgDl, closeTo(18.2, 1e-9));
    });

    test(
      'upserts unique YYYY-MM-DD check-ins and validates dates/scores',
      () async {
        await checkInRepo.upsertCheckIn(
          dateKey: '2026-06-15',
          moodScore: 4,
          energyScore: 3,
          tags: const ['calm', 'good sleep'],
          notes: 'Day 5 of cycle',
        );

        // Upserting the same date updates in place rather than duplicating.
        await checkInRepo.upsertCheckIn(
          dateKey: '2026-06-15',
          moodScore: 5,
          energyScore: 5,
          tags: const ['energized'],
          notes: 'Updated entry',
        );

        final stored = await checkInRepo.getCheckInForDate('2026-06-15');
        expect(stored, isNotNull);
        expect(stored!.moodScore, equals(5));
        expect(stored.energyScore, equals(5));
        expect(stored.tagsJson, equals(['energized']));
        expect(stored.notes, equals('Updated entry'));

        final range = await checkInRepo
            .watchCheckInsInRange(
              startDateKey: '2026-06-01',
              endDateKey: '2026-06-30',
            )
            .first;
        expect(range.length, equals(1));

        expect(
          () => checkInRepo.upsertCheckIn(dateKey: '2026-02-30', moodScore: 3),
          throwsArgumentError,
        );
        expect(
          () => checkInRepo.upsertCheckIn(dateKey: '2026-06-16', moodScore: 6),
          throwsArgumentError,
        );
      },
    );
  });
}
