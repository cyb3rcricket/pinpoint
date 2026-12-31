// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/features/check_ins/widgets/today_check_in_card.dart';

import 'dashboard_view_model.dart';
import 'widgets/active_vial_card.dart';
import 'widgets/hero_level_card.dart';
import 'widgets/hormone_chart_card.dart';

/// Primary Dashboard view showing the hero estradiol level card, interactive
/// `fl_chart` curve, and active vial usage summary.
class DashboardScreen extends StatelessWidget {
  /// Creates a [DashboardScreen] observing [viewModel].
  const DashboardScreen({super.key, required this.viewModel});

  /// Reactive dashboard ViewModel.
  final DashboardViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final state = viewModel.state;
        if (state.isLoading || state.projection == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final projection = state.projection!;
        final copy = StealthCopy(stealthMode: state.stealthMode);
        final displayCurrent = state.toDisplayUnit(projection.currentPgMl);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
          children: [
            HeroLevelCard(
              projection: projection,
              displayUnit: state.displayUnit,
              displayValue: displayCurrent,
              latestInjection: state.latestInjection,
              copy: copy,
            ),
            const SizedBox(height: 14),
            HormoneChartCard(
              projection: projection,
              selectedRange: state.selectedRange,
              onRangeSelected: viewModel.selectRange,
              displayUnit: state.displayUnit,
              copy: copy,
              labResults: state.windowLabs,
            ),
            const SizedBox(height: 14),
            TodayCheckInCard(copy: copy),
            if (state.activeVials.isNotEmpty) ...[
              const SizedBox(height: 14),
              ActiveVialCard(activeVials: state.activeVials, copy: copy),
            ],
          ],
        );
      },
    );
  }
}
