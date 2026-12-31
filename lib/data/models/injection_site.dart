// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'administration_route.dart';

/// Left or right body side used to alternate anatomical injection zones.
enum AnatomicalSide {
  /// Left side of the body.
  left,

  /// Right side of the body.
  right,
}

/// Anatomical injection zones for intramuscular (`IM`) and subcutaneous
/// (`SubQ`) estradiol self-administration and site rotation.
enum InjectionSite {
  /// Left outer thigh / vastus lateralis (`IM`).
  leftVastusLateralis(
    code: 'left_vastus_lateralis',
    displayName: 'Left Outer Thigh (Vastus Lateralis)',
    primaryRoute: AdministrationRoute.im,
    side: AnatomicalSide.left,
  ),

  /// Right outer thigh / vastus lateralis (`IM`).
  rightVastusLateralis(
    code: 'right_vastus_lateralis',
    displayName: 'Right Outer Thigh (Vastus Lateralis)',
    primaryRoute: AdministrationRoute.im,
    side: AnatomicalSide.right,
  ),

  /// Left hip / ventrogluteal (`IM`).
  leftVentrogluteal(
    code: 'left_ventrogluteal',
    displayName: 'Left Hip (Ventrogluteal)',
    primaryRoute: AdministrationRoute.im,
    side: AnatomicalSide.left,
  ),

  /// Right hip / ventrogluteal (`IM`).
  rightVentrogluteal(
    code: 'right_ventrogluteal',
    displayName: 'Right Hip (Ventrogluteal)',
    primaryRoute: AdministrationRoute.im,
    side: AnatomicalSide.right,
  ),

  /// Left upper arm / deltoid (`IM`, optional manual selection).
  leftDeltoid(
    code: 'left_deltoid',
    displayName: 'Left Upper Arm (Deltoid)',
    primaryRoute: AdministrationRoute.im,
    side: AnatomicalSide.left,
  ),

  /// Right upper arm / deltoid (`IM`, optional manual selection).
  rightDeltoid(
    code: 'right_deltoid',
    displayName: 'Right Upper Arm (Deltoid)',
    primaryRoute: AdministrationRoute.im,
    side: AnatomicalSide.right,
  ),

  /// Left abdomen (`SubQ`).
  leftAbdomen(
    code: 'left_abdomen',
    displayName: 'Left Abdomen',
    primaryRoute: AdministrationRoute.subq,
    side: AnatomicalSide.left,
  ),

  /// Right abdomen (`SubQ`).
  rightAbdomen(
    code: 'right_abdomen',
    displayName: 'Right Abdomen',
    primaryRoute: AdministrationRoute.subq,
    side: AnatomicalSide.right,
  ),

  /// Left outer thigh (`SubQ`).
  leftThighSubq(
    code: 'left_thigh_subq',
    displayName: 'Left Outer Thigh (SubQ)',
    primaryRoute: AdministrationRoute.subq,
    side: AnatomicalSide.left,
  ),

  /// Right outer thigh (`SubQ`).
  rightThighSubq(
    code: 'right_thigh_subq',
    displayName: 'Right Outer Thigh (SubQ)',
    primaryRoute: AdministrationRoute.subq,
    side: AnatomicalSide.right,
  ),

  /// Left upper buttock / flank (`SubQ`).
  leftGluteSubq(
    code: 'left_glute_subq',
    displayName: 'Left Upper Buttock / Flank (SubQ)',
    primaryRoute: AdministrationRoute.subq,
    side: AnatomicalSide.left,
  ),

  /// Right upper buttock / flank (`SubQ`).
  rightGluteSubq(
    code: 'right_glute_subq',
    displayName: 'Right Upper Buttock / Flank (SubQ)',
    primaryRoute: AdministrationRoute.subq,
    side: AnatomicalSide.right,
  );

  const InjectionSite({
    required this.code,
    required this.displayName,
    required this.primaryRoute,
    required this.side,
  });

  /// Stable serialized identifier stored in SQLite and JSON backups.
  final String code;

  /// Human-readable anatomical description.
  final String displayName;

  /// Administration route this site is primarily categorized under.
  final AdministrationRoute primaryRoute;

  /// Body side ([AnatomicalSide.left] or [AnatomicalSide.right]).
  final AnatomicalSide side;

  /// Resolves an [InjectionSite] from its serialized [code].
  ///
  /// Throws an [ArgumentError] if [code] is unrecognized.
  static InjectionSite fromCode(String code) {
    final match = tryFromCode(code);
    if (match == null) {
      throw ArgumentError.value(code, 'code', 'Unknown InjectionSite code.');
    }
    return match;
  }

  /// Resolves an [InjectionSite] from [code], or returns `null` if
  /// unrecognized.
  static InjectionSite? tryFromCode(String? code) {
    if (code == null) return null;
    for (final site in InjectionSite.values) {
      if (site.code == code) return site;
    }
    return null;
  }
}

/// Pure deterministic site-rotation recommender for IM and SubQ injections.
final class SiteRotationHelper {
  const SiteRotationHelper._();

  /// Ordered default rotation ring for lower-body intramuscular self-injection.
  static const List<InjectionSite> defaultImCycle = [
    InjectionSite.leftVastusLateralis,
    InjectionSite.rightVastusLateralis,
    InjectionSite.leftVentrogluteal,
    InjectionSite.rightVentrogluteal,
  ];

  /// Ordered default rotation ring for subcutaneous self-injection.
  static const List<InjectionSite> defaultSubqCycle = [
    InjectionSite.leftAbdomen,
    InjectionSite.rightAbdomen,
    InjectionSite.leftThighSubq,
    InjectionSite.rightThighSubq,
    InjectionSite.leftGluteSubq,
    InjectionSite.rightGluteSubq,
  ];

  /// Returns the default ordered rotation ring for [route].
  static List<InjectionSite> cycleForRoute(AdministrationRoute route) {
    return switch (route) {
      AdministrationRoute.im => defaultImCycle,
      AdministrationRoute.subq => defaultSubqCycle,
    };
  }

  /// Suggests the next [InjectionSite] given the user's [preferredRoute] and
  /// most recent logged [lastSite].
  ///
  /// If [customCycle] is supplied, it must be non-empty and overrides the
  /// default ring for [preferredRoute]. When switching routes (or transitioning
  /// off a manual site outside the ring), this chooses the first site in the
  /// target ring on the opposite [AnatomicalSide] so Left/Right alternation is
  /// preserved.
  static InjectionSite suggestNextSite({
    required AdministrationRoute preferredRoute,
    InjectionSite? lastSite,
    List<InjectionSite>? customCycle,
  }) {
    if (customCycle != null && customCycle.isEmpty) {
      throw ArgumentError.value(
        customCycle,
        'customCycle',
        'Custom rotation cycle must not be empty.',
      );
    }

    final cycle = customCycle ?? cycleForRoute(preferredRoute);
    if (lastSite == null) {
      return cycle.first;
    }

    final currentIndex = cycle.indexOf(lastSite);
    if (currentIndex >= 0) {
      return cycle[(currentIndex + 1) % cycle.length];
    }

    // Complete left -> right pairing if the user manually logged left deltoid
    // while using the standard IM rotation.
    if (customCycle == null &&
        preferredRoute == AdministrationRoute.im &&
        lastSite == InjectionSite.leftDeltoid) {
      return InjectionSite.rightDeltoid;
    }

    // Route switch or off-cycle site: pick the first site in `cycle` on the
    // opposite side of the body to preserve Left <-> Right alternation.
    final targetSide = lastSite.side == AnatomicalSide.left
        ? AnatomicalSide.right
        : AnatomicalSide.left;
    for (final candidate in cycle) {
      if (candidate.side == targetSide) {
        return candidate;
      }
    }
    return cycle.first;
  }
}
