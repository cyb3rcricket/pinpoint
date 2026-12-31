// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter_test/flutter_test.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';

void main() {
  group(
    'UnitConverters — Serum estradiol concentration (pg/mL <-> pmol/L)',
    () {
      test(
        'uses exact Transfem Science E2 molecular weight (272.38 g/mol)',
        () {
          // 100 pg/mL * (1000 / 272.38) = 367.1341508187092 pmol/L
          expect(
            UnitConverters.pgMlToPmolL(100.0),
            closeTo(367.1341508187092, 1e-9),
          );
          expect(
            UnitConverters.pgMlToPmolL(300.0),
            closeTo(1101.4024524561276, 1e-9),
          );
          expect(UnitConverters.pmolLToPgMl(1000.0), closeTo(272.38, 1e-12));
          expect(UnitConverters.pgMlToPmolL(0.0), equals(0.0));
          expect(UnitConverters.pmolLToPgMl(0.0), equals(0.0));
        },
      );

      test('round-trips through convertConcentration without drift', () {
        const originalPgMl = 245.6;
        final pmol = UnitConverters.convertConcentration(
          originalPgMl,
          from: ConcentrationUnit.pgMl,
          to: ConcentrationUnit.pmolL,
        );
        final roundTripped = UnitConverters.convertConcentration(
          pmol,
          from: ConcentrationUnit.pmolL,
          to: ConcentrationUnit.pgMl,
        );
        expect(roundTripped, closeTo(originalPgMl, 1e-11));

        expect(
          UnitConverters.convertConcentration(
            originalPgMl,
            from: ConcentrationUnit.pgMl,
            to: ConcentrationUnit.pgMl,
          ),
          equals(originalPgMl),
        );
      });

      test('rejects negative, NaN, or infinite concentration inputs', () {
        expect(() => UnitConverters.pgMlToPmolL(-0.1), throwsArgumentError);
        expect(
          () => UnitConverters.pmolLToPgMl(double.nan),
          throwsArgumentError,
        );
        expect(
          () => UnitConverters.pgMlToPmolL(double.infinity),
          throwsArgumentError,
        );
      });
    },
  );

  group(
    'UnitConverters — Vial concentration (mg/mL) <-> drawn volume (mL)',
    () {
      test(
        'computes drawn mL and U-100 units for common HRT vial strengths',
        () {
          // 4 mg from a 20 mg/mL EV vial = 0.20 mL (20 U-100 units)
          final vol20 = UnitConverters.doseMgToVolumeMl(
            doseMg: 4.0,
            concentrationMgPerMl: 20.0,
          );
          expect(vol20, closeTo(0.20, 1e-12));
          expect(
            UnitConverters.volumeMlToU100Units(vol20),
            closeTo(20.0, 1e-12),
          );

          // 5 mg from a 40 mg/mL EEn vial = 0.125 mL (12.5 U-100 units)
          final vol40 = UnitConverters.doseMgToVolumeMl(
            doseMg: 5.0,
            concentrationMgPerMl: 40.0,
          );
          expect(vol40, closeTo(0.125, 1e-12));
          expect(
            UnitConverters.volumeMlToU100Units(vol40),
            closeTo(12.5, 1e-12),
          );
          expect(
            UnitConverters.u100UnitsToVolumeMl(12.5),
            closeTo(0.125, 1e-12),
          );

          // 0.6 mL drawn from a 5 mg/mL Depo-Estradiol EC vial = 3.0 mg
          final doseEc = UnitConverters.volumeMlToDoseMg(
            volumeMl: 0.6,
            concentrationMgPerMl: 5.0,
          );
          expect(doseEc, closeTo(3.0, 1e-12));
        },
      );

      test('round-trips dose, volume, and implied concentration', () {
        const dose = 4.8;
        const conc = 40.0;
        final vol = UnitConverters.doseMgToVolumeMl(
          doseMg: dose,
          concentrationMgPerMl: conc,
        );
        expect(
          UnitConverters.volumeMlToDoseMg(
            volumeMl: vol,
            concentrationMgPerMl: conc,
          ),
          closeTo(dose, 1e-12),
        );
        expect(
          UnitConverters.doseAndVolumeToConcentrationMgPerMl(
            doseMg: dose,
            volumeMl: vol,
          ),
          closeTo(conc, 1e-12),
        );
      });

      test(
        'rejects non-positive concentrations and negative doses/volumes',
        () {
          expect(
            () => UnitConverters.doseMgToVolumeMl(
              doseMg: 4.0,
              concentrationMgPerMl: 0.0,
            ),
            throwsArgumentError,
          );
          expect(
            () => UnitConverters.volumeMlToDoseMg(
              volumeMl: -0.1,
              concentrationMgPerMl: 40.0,
            ),
            throwsArgumentError,
          );
          expect(
            () => UnitConverters.doseAndVolumeToConcentrationMgPerMl(
              doseMg: 4.0,
              volumeMl: 0.0,
            ),
            throwsArgumentError,
          );
        },
      );
    },
  );
}
