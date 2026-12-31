// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/features/dashboard/dashboard_screen.dart';
import 'package:pinpoint/features/dashboard/dashboard_view_model.dart';
import 'package:pinpoint/features/history/history_screen.dart';
import 'package:pinpoint/features/labs/labs_screen.dart';
import 'package:pinpoint/features/labs/log_lab_sheet.dart';
import 'package:pinpoint/features/log_shot/log_shot_sheet.dart';
import 'package:pinpoint/features/regimen/regimen_screen.dart';

/// Root adaptive 4-tab shell (`Dashboard`, `Labs`, `History`, `Regimen`) with
/// a contextual FloatingActionButton (`+ Log Shot` / `+ Log Lab`).
///
/// Switches smoothly between a bottom [NavigationBar] on mobile/compact widths
/// (`<= 680px`) and a side [NavigationRail] + centered max-width content canvas
/// on wide/desktop windows.
class PinpointShell extends StatefulWidget {
  /// Creates the root [PinpointShell].
  const PinpointShell({super.key});

  @override
  State<PinpointShell> createState() => _PinpointShellState();
}

class _PinpointShellState extends State<PinpointShell> {
  static const double _wideBreakpoint = 680.0;

  int _selectedIndex = 0;
  DashboardViewModel? _dashboardViewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_dashboardViewModel == null) {
      final deps = AppScope.of(context);
      _dashboardViewModel = DashboardViewModel(
        injectionRepository: deps.injectionRepository,
        vialRepository: deps.vialRepository,
        labResultRepository: deps.labResultRepository,
        settingsRepository: deps.settingsRepository,
        clock: deps.clock,
      );
    }
  }

  @override
  void dispose() {
    _dashboardViewModel?.dispose();
    super.dispose();
  }

  Future<void> _openLogShot() async {
    await LogShotSheet.show(context);
  }

  Future<void> _openLogLab() async {
    await LogLabSheet.show(context);
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return StreamBuilder<RegimenSettings>(
      stream: deps.settingsRepository.watchSettings(),
      builder: (context, snapshot) {
        final stealthMode = snapshot.data?.stealthMode ?? false;
        final copy = StealthCopy(stealthMode: stealthMode);

        final tabs = <Widget>[
          DashboardScreen(viewModel: _dashboardViewModel!),
          LabsScreen(copy: copy),
          HistoryScreen(copy: copy, onLogShotRequested: _openLogShot),
          const RegimenScreen(),
        ];

        final isLabsTab = _selectedIndex == 1;
        final isRegimenTab = _selectedIndex == 3;
        final Widget? fab = isRegimenTab
            ? null
            : FloatingActionButton.extended(
                key: Key(isLabsTab ? 'log_lab_fab' : 'log_shot_fab'),
                onPressed: isLabsTab ? _openLogLab : _openLogShot,
                icon: const Icon(Icons.add_rounded),
                label: Text(
                  isLabsTab ? copy.logLabActionLabel : copy.logActionLabel,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              );

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > _wideBreakpoint;

            if (isWide) {
              return Scaffold(
                floatingActionButton: fab,
                body: SafeArea(
                  child: Row(
                    children: [
                      NavigationRail(
                        selectedIndex: _selectedIndex,
                        onDestinationSelected: (idx) =>
                            setState(() => _selectedIndex = idx),
                        labelType: NavigationRailLabelType.all,
                        leading: Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 20),
                          child: Column(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  Icons.timeline_rounded,
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Pinpoint',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        destinations: [
                          NavigationRailDestination(
                            icon: const Icon(Icons.insights_outlined),
                            selectedIcon: const Icon(Icons.insights_rounded),
                            label: Text(copy.dashboardTab),
                          ),
                          NavigationRailDestination(
                            icon: const Icon(Icons.science_outlined),
                            selectedIcon: const Icon(Icons.science_rounded),
                            label: Text(copy.labsTab),
                          ),
                          NavigationRailDestination(
                            icon: const Icon(Icons.history_rounded),
                            selectedIcon: const Icon(Icons.history_rounded),
                            label: Text(copy.historyTab),
                          ),
                          NavigationRailDestination(
                            icon: const Icon(Icons.tune_rounded),
                            selectedIcon: const Icon(Icons.tune_rounded),
                            label: Text(copy.regimenTab),
                          ),
                        ],
                      ),
                      VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: scheme.outlineVariant,
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            _TopHeaderBar(copy: copy),
                            Expanded(
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 840,
                                  ),
                                  child: IndexedStack(
                                    index: _selectedIndex,
                                    children: tabs,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Scaffold(
              appBar: AppBar(
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pinpoint',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(
                      copy.appSubtitle,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              body: IndexedStack(index: _selectedIndex, children: tabs),
              floatingActionButton: fab,
              bottomNavigationBar: NavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (idx) =>
                    setState(() => _selectedIndex = idx),
                destinations: [
                  NavigationDestination(
                    key: const Key('nav_tab_dashboard'),
                    icon: const Icon(Icons.insights_outlined),
                    selectedIcon: const Icon(Icons.insights_rounded),
                    label: copy.dashboardTab,
                  ),
                  NavigationDestination(
                    key: const Key('nav_tab_labs'),
                    icon: const Icon(Icons.science_outlined),
                    selectedIcon: const Icon(Icons.science_rounded),
                    label: copy.labsTab,
                  ),
                  NavigationDestination(
                    key: const Key('nav_tab_history'),
                    icon: const Icon(Icons.history_outlined),
                    selectedIcon: const Icon(Icons.history_rounded),
                    label: copy.historyTab,
                  ),
                  NavigationDestination(
                    key: const Key('nav_tab_regimen'),
                    icon: const Icon(Icons.tune_outlined),
                    selectedIcon: const Icon(Icons.tune_rounded),
                    label: copy.regimenTab,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _TopHeaderBar extends StatelessWidget {
  const _TopHeaderBar({required this.copy});

  final StealthCopy copy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Row(
            children: [
              Text(
                'Pinpoint',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '·  ${copy.appSubtitle}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
