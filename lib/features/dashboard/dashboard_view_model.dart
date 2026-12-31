// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/pk_projection.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/repositories/injection_repository.dart';
import 'package:pinpoint/data/repositories/settings_repository.dart';
import 'package:pinpoint/data/repositories/vial_repository.dart';

/// Immutable presentation snapshot for the Dashboard screen.
class DashboardState {
  /// Creates an immutable [DashboardState].
  const DashboardState({
    required this.isLoading,
    required this.selectedRange,
    required this.settings,
    required this.projection,
    required this.latestInjection,
    required this.activeVials,
  });

  /// Whether initial database streams are still resolving.
  final bool isLoading;

  /// Currently selected chart time window (`7D`, `14D`, `30D`, `90D`).
  final ChartRange selectedRange;

  /// Current singleton regimen settings, or `null` while loading.
  final RegimenSettings? settings;

  /// Computed historical + projected curve data, or `null` while loading.
  final PkProjectionResult? projection;

  /// Most recent logged injection row, if any.
  final Injection? latestInjection;

  /// Active vials with cumulative drawn volume and estimated remaining `mL`.
  final List<VialUsage> activeVials;

  /// Active display concentration unit (`pg/mL` or `pmol/L`).
  ConcentrationUnit get displayUnit =>
      settings?.displayUnit ?? ConcentrationUnit.pgMl;

  /// Whether discreet stealth labels are active.
  bool get stealthMode => settings?.stealthMode ?? false;

  /// Converts a raw `pg/mL` concentration into [displayUnit].
  double toDisplayUnit(double pgMl) {
    return UnitConverters.convertConcentration(
      pgMl,
      from: ConcentrationUnit.pgMl,
      to: displayUnit,
    );
  }
}

/// Reactive ViewModel coordinating Drift database streams into a live
/// [DashboardState] for the Dashboard UI.
class DashboardViewModel extends ChangeNotifier {
  /// Creates and starts a [DashboardViewModel].
  DashboardViewModel({
    required this._injectionRepository,
    required this._vialRepository,
    required this._settingsRepository,
    required this._clock,
    ChartRange initialRange = ChartRange.days14,
  }) : _selectedRange = initialRange {
    _init();
  }

  final InjectionRepository _injectionRepository;
  final VialRepository _vialRepository;
  final SettingsRepository _settingsRepository;
  final Clock _clock;

  ChartRange _selectedRange;
  RegimenSettings? _settings;
  List<InjectionEvent>? _windowEvents;
  Injection? _latestInjection;
  bool _latestLoaded = false;
  List<VialUsage> _activeVials = const [];
  bool _vialsLoaded = false;
  PkProjectionResult? _projection;

  DateTime? _subscribedAt;
  StreamSubscription<RegimenSettings>? _settingsSub;
  StreamSubscription<List<InjectionEvent>>? _eventsSub;
  StreamSubscription<Injection?>? _latestSub;
  StreamSubscription<List<VialUsage>>? _vialsSub;
  Timer? _minuteTicker;

  /// Current immutable UI snapshot.
  DashboardState get state => DashboardState(
    isLoading:
        _settings == null ||
        _windowEvents == null ||
        !_latestLoaded ||
        !_vialsLoaded,
    selectedRange: _selectedRange,
    settings: _settings,
    projection: _projection,
    latestInjection: _latestInjection,
    activeVials: _activeVials,
  );

  /// Switches the active chart range and refreshes the lookback query window.
  void selectRange(ChartRange range) {
    if (_selectedRange == range) return;
    _selectedRange = range;
    _subscribeWindowEvents();
    _recomputeProjection();
    notifyListeners();
  }

  /// Re-evaluates the curve against the current [Clock] reading.
  void refreshNow() {
    final subscribedAt = _subscribedAt;
    if (subscribedAt != null &&
        _clock().toUtc().difference(subscribedAt.toUtc()).abs() >=
            const Duration(hours: 12)) {
      _subscribeWindowEvents();
    }
    _recomputeProjection();
    notifyListeners();
  }

  void _init() {
    _settingsSub = _settingsRepository.watchSettings().listen((settings) {
      _settings = settings;
      _recomputeProjection();
      notifyListeners();
    });

    _latestSub = _injectionRepository.watchLatestInjection().listen((
      latestRow,
    ) {
      _latestInjection = latestRow;
      _latestLoaded = true;
      notifyListeners();
    });

    _vialsSub = _vialRepository.watchVialsWithUsage().listen((vials) {
      _activeVials = vials;
      _vialsLoaded = true;
      notifyListeners();
    });

    _subscribeWindowEvents();

    _minuteTicker = Timer.periodic(const Duration(minutes: 1), (_) {
      refreshNow();
    });
  }

  void _subscribeWindowEvents() {
    _eventsSub?.cancel();
    final now = _clock();
    _subscribedAt = now;
    final windowStart = now.subtract(_selectedRange.pastDuration);

    _eventsSub = _injectionRepository
        .watchInjectionEventsForPkWindow(windowStart: windowStart)
        .listen((events) {
          _windowEvents = events;
          _recomputeProjection();
          notifyListeners();
        });
  }

  void _recomputeProjection() {
    final settings = _settings;
    final events = _windowEvents;
    if (settings == null || events == null) return;

    final now = _clock();
    _projection = PkProjection.buildForRange(
      loggedInjections: events,
      now: now,
      range: _selectedRange,
      config: RegimenProjectionConfig(
        defaultEster: settings.defaultEster,
        defaultDoseMg: settings.defaultDoseMg,
        intervalDays: settings.intervalDays,
        baselinePgMl: settings.baselinePgMl,
      ),
    );
  }

  @override
  void dispose() {
    _minuteTicker?.cancel();
    _settingsSub?.cancel();
    _eventsSub?.cancel();
    _latestSub?.cancel();
    _vialsSub?.cancel();
    super.dispose();
  }
}
