// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/models/administration_route.dart';
import 'package:pinpoint/data/models/injection_site.dart';

/// Normalized `(x, y)` coordinates (`0.0 .. 1.0`) for an anatomical zone
/// inside the centered body silhouette figure rectangle.
class _ZoneAnchor {
  const _ZoneAnchor({
    required this.site,
    required this.nx,
    required this.ny,
    required this.shortLabel,
  });

  final InjectionSite site;
  final double nx;
  final double ny;
  final String shortLabel;
}

/// Interactive `CustomPainter` body-map and chip picker for `IM` and `SubQ`
/// injection site rotation.
///
/// Renders the most recently used [previousSite] in a muted tone, highlights
/// [recommendedSite] (opposite side) with a soft accent halo, and fills
/// [selectedSite] in the primary accent.
class BodySitePicker extends StatelessWidget {
  /// Creates a [BodySitePicker].
  const BodySitePicker({
    super.key,
    required this.route,
    required this.selectedSite,
    required this.previousSite,
    required this.recommendedSite,
    required this.onSiteChanged,
    this.copy = const StealthCopy(stealthMode: false),
  });

  /// Active parenteral route (`IM` or `SubQ`) determining displayed zones.
  final AdministrationRoute route;

  /// Currently selected site (nullable when recording an unsited backfill).
  final InjectionSite? selectedSite;

  /// Most recently logged site from history, shown muted for rotation clarity.
  final InjectionSite? previousSite;

  /// Recommended next site from [SiteRotationHelper].
  final InjectionSite recommendedSite;

  /// Callback invoked when the user taps a zone on the body map or chips.
  final ValueChanged<InjectionSite?> onSiteChanged;

  /// Normal vs. stealth label resolver.
  final StealthCopy copy;

  // Patient-perspective coordinates inside the centered figure rect (Left side
  // of patient drawn on left half of schematic with clear "LEFT" and "RIGHT"
  // badges so orientation is unambiguous).
  static const List<_ZoneAnchor> _imAnchors = [
    _ZoneAnchor(
      site: InjectionSite.leftDeltoid,
      nx: 0.19,
      ny: 0.23,
      shortLabel: 'L Arm',
    ),
    _ZoneAnchor(
      site: InjectionSite.rightDeltoid,
      nx: 0.81,
      ny: 0.23,
      shortLabel: 'R Arm',
    ),
    _ZoneAnchor(
      site: InjectionSite.leftVentrogluteal,
      nx: 0.30,
      ny: 0.54,
      shortLabel: 'L Hip',
    ),
    _ZoneAnchor(
      site: InjectionSite.rightVentrogluteal,
      nx: 0.70,
      ny: 0.54,
      shortLabel: 'R Hip',
    ),
    _ZoneAnchor(
      site: InjectionSite.leftVastusLateralis,
      nx: 0.33,
      ny: 0.77,
      shortLabel: 'L Thigh',
    ),
    _ZoneAnchor(
      site: InjectionSite.rightVastusLateralis,
      nx: 0.67,
      ny: 0.77,
      shortLabel: 'R Thigh',
    ),
  ];

  static const List<_ZoneAnchor> _subqAnchors = [
    _ZoneAnchor(
      site: InjectionSite.leftAbdomen,
      nx: 0.38,
      ny: 0.40,
      shortLabel: 'L Abdomen',
    ),
    _ZoneAnchor(
      site: InjectionSite.rightAbdomen,
      nx: 0.62,
      ny: 0.40,
      shortLabel: 'R Abdomen',
    ),
    _ZoneAnchor(
      site: InjectionSite.leftGluteSubq,
      nx: 0.28,
      ny: 0.55,
      shortLabel: 'L Flank',
    ),
    _ZoneAnchor(
      site: InjectionSite.rightGluteSubq,
      nx: 0.72,
      ny: 0.55,
      shortLabel: 'R Flank',
    ),
    _ZoneAnchor(
      site: InjectionSite.leftThighSubq,
      nx: 0.34,
      ny: 0.77,
      shortLabel: 'L Thigh',
    ),
    _ZoneAnchor(
      site: InjectionSite.rightThighSubq,
      nx: 0.66,
      ny: 0.77,
      shortLabel: 'R Thigh',
    ),
  ];

  static List<_ZoneAnchor> _anchorsForRoute(AdministrationRoute route) =>
      route == AdministrationRoute.im ? _imAnchors : _subqAnchors;

  static List<_ZoneAnchor> _stealthOrderedAnchors(AdministrationRoute route) {
    final anchorBySite = {
      for (final anchor in _anchorsForRoute(route)) anchor.site: anchor,
    };
    final orderedSites = route == AdministrationRoute.im
        ? const [
            InjectionSite.leftVastusLateralis,
            InjectionSite.rightVastusLateralis,
            InjectionSite.leftVentrogluteal,
            InjectionSite.rightVentrogluteal,
            InjectionSite.leftDeltoid,
            InjectionSite.rightDeltoid,
          ]
        : const [
            InjectionSite.leftAbdomen,
            InjectionSite.rightAbdomen,
            InjectionSite.leftThighSubq,
            InjectionSite.rightThighSubq,
            InjectionSite.leftGluteSubq,
            InjectionSite.rightGluteSubq,
          ];
    return [for (final site in orderedSites) anchorBySite[site]!];
  }

  static Rect _resolveFigureRect(Size size) {
    const targetAspect = 0.88;
    final availWidth = (size.width - 28).clamp(0.0, double.infinity);
    final availHeight = (size.height - 16).clamp(0.0, double.infinity);
    if (availWidth <= 0 || availHeight <= 0) {
      return Offset.zero & size;
    }

    double figWidth = availHeight * targetAspect;
    double figHeight = availHeight;
    if (figWidth > availWidth) {
      figWidth = availWidth;
      figHeight = figWidth / targetAspect;
    }
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: figWidth,
      height: figHeight,
    );
  }

  static Offset _anchorOffset(_ZoneAnchor anchor, Rect figRect) => Offset(
    figRect.left + anchor.nx * figRect.width,
    figRect.top + anchor.ny * figRect.height,
  );

  /// Computes the exact canvas-space center of [site] for [route] within a
  /// canvas of [canvasSize], matching [_handleCanvasTap] and painting.
  @visibleForTesting
  static Offset anchorPositionForTesting({
    required AdministrationRoute route,
    required InjectionSite site,
    required Size canvasSize,
  }) {
    final anchor = _anchorsForRoute(
      route,
    ).firstWhere((element) => element.site == site);
    return _anchorOffset(anchor, _resolveFigureRect(canvasSize));
  }

  List<_ZoneAnchor> get _activeAnchors => _anchorsForRoute(route);

  void _handleCanvasTap(TapUpDetails details, Size size) {
    final tap = details.localPosition;
    final figRect = _resolveFigureRect(size);
    _ZoneAnchor? closest;
    var bestDist = 38.0; // generous touch radius around each target ring

    for (final anchor in _activeAnchors) {
      final pt = _anchorOffset(anchor, figRect);
      final dist = (pt - tap).distance;
      if (dist < bestDist) {
        bestDist = dist;
        closest = anchor;
      }
    }

    if (closest != null) {
      onSiteChanged(closest.site);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final anchors = _activeAnchors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!copy.stealthMode) ...[
          Container(
            height: 236,
            width: double.infinity,
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final canvasSize = Size(
                  constraints.maxWidth,
                  constraints.maxHeight,
                );
                return GestureDetector(
                  key: const Key('body_site_canvas'),
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) => _handleCanvasTap(details, canvasSize),
                  child: CustomPaint(
                    size: canvasSize,
                    painter: _BodySilhouettePainter(
                      route: route,
                      anchors: anchors,
                      selectedSite: selectedSite,
                      previousSite: previousSite,
                      recommendedSite: recommendedSite,
                      scheme: scheme,
                      labelStyle:
                          theme.textTheme.labelSmall ??
                          const TextStyle(fontSize: 11),
                    ),
                  ),
                );
              },
            ),
          ),
        ] else
          _StealthZoneGrid(
            anchors: _stealthOrderedAnchors(route),
            selectedSite: selectedSite,
            previousSite: previousSite,
            recommendedSite: recommendedSite,
            copy: copy,
            onSiteChanged: onSiteChanged,
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            _SiteLegendDot(
              color: scheme.primary,
              filled: true,
              label: 'Selected',
            ),
            _SiteLegendDot(
              color: scheme.secondary,
              filled: false,
              tintFill: scheme.secondary.withValues(alpha: 0.2),
              label: 'Suggested',
            ),
            _SiteLegendDot(
              color: scheme.outline,
              filled: false,
              innerDot: true,
              label: 'Previous',
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (!copy.stealthMode)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final anchor in anchors)
                ChoiceChip(
                  key: Key('site_chip_${anchor.site.code}'),
                  label: Text(copy.siteChipLabel(anchor.site)),
                  selected: selectedSite == anchor.site,
                  avatar:
                      anchor.site == recommendedSite &&
                          selectedSite != anchor.site
                      ? Icon(
                          Icons.auto_awesome_rounded,
                          size: 14,
                          color: scheme.secondary,
                        )
                      : null,
                  onSelected: (isSelected) {
                    onSiteChanged(isSelected ? anchor.site : null);
                  },
                ),
              ChoiceChip(
                key: const Key('site_chip_none'),
                label: const Text('Unspecified'),
                selected: selectedSite == null,
                onSelected: (_) => onSiteChanged(null),
              ),
            ],
          )
        else
          ChoiceChip(
            key: const Key('site_chip_none'),
            label: const Text('Unspecified'),
            selected: selectedSite == null,
            onSelected: (_) => onSiteChanged(null),
          ),
      ],
    );
  }
}

class _StealthZoneGrid extends StatelessWidget {
  const _StealthZoneGrid({
    required this.anchors,
    required this.selectedSite,
    required this.previousSite,
    required this.recommendedSite,
    required this.copy,
    required this.onSiteChanged,
  });

  final List<_ZoneAnchor> anchors;
  final InjectionSite? selectedSite;
  final InjectionSite? previousSite;
  final InjectionSite recommendedSite;
  final StealthCopy copy;
  final ValueChanged<InjectionSite?> onSiteChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      key: const Key('stealth_zone_grid'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tileWidth = (constraints.maxWidth - 8) / 2;
          final compactTile = tileWidth < 220;

          bool hasBadge(_ZoneAnchor a) =>
              a.site == recommendedSite || a.site == previousSite;

          return Column(
            children: [
              for (var i = 0; i < anchors.length; i += 2) ...[
                if (i > 0) const SizedBox(height: 8),
                Builder(
                  builder: (context) {
                    final rowHasBadge =
                        hasBadge(anchors[i]) ||
                        (i + 1 < anchors.length && hasBadge(anchors[i + 1]));
                    final enforceMinHeight = compactTile && rowHasBadge;
                    return Row(
                      children: [
                        Expanded(
                          child: _buildTile(
                            context,
                            anchors[i],
                            compactTile: compactTile,
                            enforceBadgeRowMinHeight: enforceMinHeight,
                          ),
                        ),
                        if (i + 1 < anchors.length) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildTile(
                              context,
                              anchors[i + 1],
                              compactTile: compactTile,
                              enforceBadgeRowMinHeight: enforceMinHeight,
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildTile(
    BuildContext context,
    _ZoneAnchor anchor, {
    required bool compactTile,
    required bool enforceBadgeRowMinHeight,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isSelected = anchor.site == selectedSite;
    final isRecommended = anchor.site == recommendedSite;
    final isPrevious = anchor.site == previousSite;

    final Color backgroundColor = isSelected
        ? scheme.primaryContainer
        : (isRecommended
              ? Color.alphaBlend(
                  scheme.secondary.withValues(alpha: 0.14),
                  scheme.surfaceContainerLow,
                )
              : (isPrevious
                    ? Color.alphaBlend(
                        scheme.outline.withValues(alpha: 0.14),
                        scheme.surfaceContainerLow,
                      )
                    : scheme.surfaceContainerLow));

    final Color borderColor = isSelected
        ? scheme.primary
        : (isRecommended
              ? scheme.secondary
              : (isPrevious ? scheme.outline : scheme.outlineVariant));
    final double borderWidth = isSelected || isRecommended
        ? 1.8
        : (isPrevious ? 1.6 : 1.0);

    final IconData leadingIcon = isSelected
        ? Icons.check_circle_rounded
        : (isRecommended
              ? Icons.auto_awesome_rounded
              : (isPrevious
                    ? Icons.history_rounded
                    : Icons.radio_button_unchecked_rounded));
    final Color iconColor = isSelected
        ? scheme.primary
        : (isRecommended
              ? scheme.secondary
              : (isPrevious ? scheme.onSurfaceVariant : scheme.outline));

    final labelText = Text(
      copy.siteChipLabel(anchor.site),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.labelLarge?.copyWith(
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        color: isSelected ? scheme.onPrimaryContainer : scheme.onSurface,
      ),
    );

    final Widget? badge = isRecommended
        ? Container(
            key: Key('stealth_badge_suggested_${anchor.site.code}'),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: scheme.secondary, width: 1),
            ),
            child: Text(
              'Suggested',
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: scheme.onSecondaryContainer,
              ),
            ),
          )
        : (isPrevious
              ? Container(
                  key: Key('stealth_badge_previous_${anchor.site.code}'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: scheme.outline, width: 1),
                  ),
                  child: Text(
                    'Previous',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                )
              : null);

    return InkWell(
      key: Key('site_chip_${anchor.site.code}'),
      borderRadius: BorderRadius.circular(12),
      onTap: () => onSiteChanged(isSelected ? null : anchor.site),
      child: Container(
        constraints: enforceBadgeRowMinHeight
            ? const BoxConstraints(minHeight: 62)
            : null,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: borderWidth),
        ),
        child: compactTile
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Icon(leadingIcon, size: 16, color: iconColor),
                      const SizedBox(width: 6),
                      Expanded(child: labelText),
                    ],
                  ),
                  if (badge != null) ...[const SizedBox(height: 5), badge],
                ],
              )
            : Row(
                children: [
                  Icon(leadingIcon, size: 16, color: iconColor),
                  const SizedBox(width: 8),
                  Expanded(child: labelText),
                  if (badge != null) ...[const SizedBox(width: 6), badge],
                ],
              ),
      ),
    );
  }
}

class _BodySilhouettePainter extends CustomPainter {
  const _BodySilhouettePainter({
    required this.route,
    required this.anchors,
    required this.selectedSite,
    required this.previousSite,
    required this.recommendedSite,
    required this.scheme,
    required this.labelStyle,
  });

  final AdministrationRoute route;
  final List<_ZoneAnchor> anchors;
  final InjectionSite? selectedSite;
  final InjectionSite? previousSite;
  final InjectionSite recommendedSite;
  final ColorScheme scheme;
  final TextStyle labelStyle;

  Offset _p(Rect r, double dx, double y) =>
      Offset(r.center.dx + dx * r.width, r.top + y * r.height);

  Path _buildSubqPath(Rect r) {
    final path = Path()..moveTo(_p(r, 0.00, 0.06).dx, _p(r, 0.00, 0.06).dy);

    void cubic(
      double c1x,
      double c1y,
      double c2x,
      double c2y,
      double x,
      double y,
    ) {
      final c1 = _p(r, c1x, c1y);
      final c2 = _p(r, c2x, c2y);
      final end = _p(r, x, y);
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
    }

    // Right side (top -> thigh -> center pelvic arch)
    cubic(0.11, 0.06, 0.22, 0.08, 0.24, 0.15);
    cubic(0.25, 0.22, 0.18, 0.29, 0.18, 0.37);
    cubic(0.18, 0.44, 0.28, 0.48, 0.28, 0.57);
    cubic(0.28, 0.67, 0.26, 0.80, 0.23, 0.92);
    cubic(0.22, 0.96, 0.07, 0.96, 0.06, 0.92);
    cubic(0.05, 0.81, 0.045, 0.70, 0.03, 0.65);
    cubic(0.015, 0.62, -0.015, 0.62, -0.03, 0.65);

    // Mirrored left side (pelvic arch -> thigh -> flank -> waist -> chest cap)
    cubic(-0.045, 0.70, -0.05, 0.81, -0.06, 0.92);
    cubic(-0.07, 0.96, -0.22, 0.96, -0.23, 0.92);
    cubic(-0.26, 0.80, -0.28, 0.67, -0.28, 0.57);
    cubic(-0.28, 0.48, -0.18, 0.44, -0.18, 0.37);
    cubic(-0.18, 0.29, -0.25, 0.22, -0.24, 0.15);
    cubic(-0.22, 0.08, -0.11, 0.06, 0.00, 0.06);

    path.close();
    return path;
  }

  Path _buildImPath(Rect r) {
    final path = Path()..moveTo(_p(r, 0.00, 0.04).dx, _p(r, 0.00, 0.04).dy);

    void cubic(
      double c1x,
      double c1y,
      double c2x,
      double c2y,
      double x,
      double y,
    ) {
      final c1 = _p(r, c1x, c1y);
      final c2 = _p(r, c2x, c2y);
      final end = _p(r, x, y);
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
    }

    // Right side (neck/shoulder -> deltoid -> arm cuff -> axilla -> waist -> hip -> thigh)
    cubic(0.09, 0.04, 0.24, 0.06, 0.32, 0.13);
    cubic(0.39, 0.19, 0.39, 0.28, 0.36, 0.35);
    cubic(0.34, 0.39, 0.26, 0.38, 0.25, 0.34);
    cubic(0.24, 0.30, 0.23, 0.25, 0.21, 0.25);
    cubic(0.19, 0.25, 0.17, 0.32, 0.17, 0.39);
    cubic(0.17, 0.46, 0.25, 0.49, 0.25, 0.57);
    cubic(0.25, 0.67, 0.24, 0.81, 0.21, 0.93);
    cubic(0.20, 0.965, 0.065, 0.965, 0.055, 0.93);
    cubic(0.045, 0.81, 0.04, 0.70, 0.028, 0.65);
    cubic(0.014, 0.62, -0.014, 0.62, -0.028, 0.65);

    // Mirrored left side
    cubic(-0.04, 0.70, -0.045, 0.81, -0.055, 0.93);
    cubic(-0.065, 0.965, -0.20, 0.965, -0.21, 0.93);
    cubic(-0.24, 0.81, -0.25, 0.67, -0.25, 0.57);
    cubic(-0.25, 0.49, -0.17, 0.46, -0.17, 0.39);
    cubic(-0.17, 0.32, -0.19, 0.25, -0.21, 0.25);
    cubic(-0.23, 0.25, -0.24, 0.30, -0.25, 0.34);
    cubic(-0.26, 0.38, -0.34, 0.39, -0.36, 0.35);
    cubic(-0.39, 0.28, -0.39, 0.19, -0.32, 0.13);
    cubic(-0.24, 0.06, -0.09, 0.04, 0.00, 0.04);

    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final figRect = BodySitePicker._resolveFigureRect(size);

    final bodyFill = Paint()
      ..color = scheme.surfaceContainerHighest.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    final bodyStroke = Paint()
      ..color = scheme.outline.withValues(alpha: 0.55)
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final silhouette = route == AdministrationRoute.im
        ? _buildImPath(figRect)
        : _buildSubqPath(figRect);

    canvas.drawPath(silhouette, bodyFill);
    canvas.drawPath(silhouette, bodyStroke);

    // Subtle interior anatomical guide lines.
    final guidePaint = Paint()
      ..color = scheme.outline.withValues(alpha: 0.28)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    if (route == AdministrationRoute.subq) {
      // Navel marker
      canvas.drawCircle(_p(figRect, 0.0, 0.41), 2.2, guidePaint);
      // Gentle iliac/pelvic contour arcs
      final leftPelvis = Path()
        ..moveTo(_p(figRect, -0.18, 0.48).dx, _p(figRect, -0.18, 0.48).dy)
        ..quadraticBezierTo(
          _p(figRect, -0.11, 0.56).dx,
          _p(figRect, -0.11, 0.56).dy,
          _p(figRect, -0.04, 0.60).dx,
          _p(figRect, -0.04, 0.60).dy,
        );
      final rightPelvis = Path()
        ..moveTo(_p(figRect, 0.18, 0.48).dx, _p(figRect, 0.18, 0.48).dy)
        ..quadraticBezierTo(
          _p(figRect, 0.11, 0.56).dx,
          _p(figRect, 0.11, 0.56).dy,
          _p(figRect, 0.04, 0.60).dx,
          _p(figRect, 0.04, 0.60).dy,
        );
      canvas.drawPath(leftPelvis, guidePaint);
      canvas.drawPath(rightPelvis, guidePaint);
    } else {
      // Gentle collarbone arc
      final collarArc = Path()
        ..moveTo(_p(figRect, -0.09, 0.08).dx, _p(figRect, -0.09, 0.08).dy)
        ..quadraticBezierTo(
          _p(figRect, 0.0, 0.13).dx,
          _p(figRect, 0.0, 0.13).dy,
          _p(figRect, 0.09, 0.08).dx,
          _p(figRect, 0.09, 0.08).dy,
        );
      canvas.drawPath(collarArc, guidePaint);

      // Gentle hip/pelvic contour guide arcs
      final leftHip = Path()
        ..moveTo(_p(figRect, -0.17, 0.48).dx, _p(figRect, -0.17, 0.48).dy)
        ..quadraticBezierTo(
          _p(figRect, -0.10, 0.56).dx,
          _p(figRect, -0.10, 0.56).dy,
          _p(figRect, -0.035, 0.60).dx,
          _p(figRect, -0.035, 0.60).dy,
        );
      final rightHip = Path()
        ..moveTo(_p(figRect, 0.17, 0.48).dx, _p(figRect, 0.17, 0.48).dy)
        ..quadraticBezierTo(
          _p(figRect, 0.10, 0.56).dx,
          _p(figRect, 0.10, 0.56).dy,
          _p(figRect, 0.035, 0.60).dx,
          _p(figRect, 0.035, 0.60).dy,
        );
      canvas.drawPath(leftHip, guidePaint);
      canvas.drawPath(rightHip, guidePaint);
    }

    // Subtle L / R orientation badges in top corners.
    final badgeStyle = labelStyle.copyWith(
      color: scheme.onSurfaceVariant,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.8,
    );
    _drawText(canvas, 'LEFT', const Offset(16, 12), badgeStyle);
    final rightTp = TextPainter(
      text: TextSpan(text: 'RIGHT', style: badgeStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    rightTp.paint(canvas, Offset(size.width - rightTp.width - 16, 12));

    // Draw interactive anatomical target zones.
    for (final anchor in anchors) {
      final center = BodySitePicker._anchorOffset(anchor, figRect);
      final isSelected = anchor.site == selectedSite;
      final isRecommended = anchor.site == recommendedSite;
      final isPrevious = anchor.site == previousSite;

      if (isRecommended) {
        final haloPaint = Paint()
          ..color = scheme.secondary.withValues(alpha: 0.22)
          ..style = PaintingStyle.fill;
        final haloRing = Paint()
          ..color = scheme.secondary
          ..strokeWidth = 2.0
          ..style = PaintingStyle.stroke;
        canvas.drawCircle(center, 18.5, haloPaint);
        canvas.drawCircle(center, 18.5, haloRing);
      }

      if (isSelected) {
        final selectedFill = Paint()
          ..color = scheme.primary
          ..style = PaintingStyle.fill;
        final outerRing = Paint()
          ..color = scheme.onPrimary.withValues(alpha: 0.9)
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke;
        final innerDot = Paint()
          ..color = scheme.onPrimary
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, 13.5, selectedFill);
        canvas.drawCircle(center, 13.5, outerRing);
        canvas.drawCircle(center, 4.5, innerDot);
      } else if (isPrevious) {
        final prevFill = Paint()
          ..color = Color.alphaBlend(
            scheme.outline.withValues(alpha: 0.14),
            scheme.surfaceContainerLowest,
          )
          ..style = PaintingStyle.fill;
        final prevRing = Paint()
          ..color = scheme.outline
          ..strokeWidth = 2.2
          ..style = PaintingStyle.stroke;
        final prevCore = Paint()
          ..color = scheme.outline
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, 11.5, prevFill);
        canvas.drawCircle(center, 11.5, prevRing);
        canvas.drawCircle(center, 3.8, prevCore);
      } else if (isRecommended) {
        final recFill = Paint()
          ..color = Color.alphaBlend(
            scheme.secondary.withValues(alpha: 0.16),
            scheme.surfaceContainerLowest,
          )
          ..style = PaintingStyle.fill;
        final recRing = Paint()
          ..color = scheme.secondary
          ..strokeWidth = 2.0
          ..style = PaintingStyle.stroke;
        final recCore = Paint()
          ..color = scheme.secondary
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, 11.5, recFill);
        canvas.drawCircle(center, 11.5, recRing);
        canvas.drawCircle(center, 3.2, recCore);
      } else {
        final idleFill = Paint()
          ..color = Color.alphaBlend(
            scheme.primary.withValues(alpha: 0.08),
            scheme.surfaceContainerLowest,
          )
          ..style = PaintingStyle.fill;
        final idleRing = Paint()
          ..color = scheme.onSurfaceVariant.withValues(alpha: 0.78)
          ..strokeWidth = 1.9
          ..style = PaintingStyle.stroke;
        final idlePip = Paint()
          ..color = scheme.onSurfaceVariant.withValues(alpha: 0.55)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, 11.5, idleFill);
        canvas.drawCircle(center, 11.5, idleRing);
        canvas.drawCircle(center, 2.6, idlePip);
      }
    }
  }

  void _drawText(Canvas canvas, String text, Offset offset, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _BodySilhouettePainter oldDelegate) =>
      oldDelegate.route != route ||
      oldDelegate.selectedSite != selectedSite ||
      oldDelegate.previousSite != previousSite ||
      oldDelegate.recommendedSite != recommendedSite ||
      oldDelegate.anchors != anchors ||
      oldDelegate.scheme != scheme;
}

class _SiteLegendDot extends StatelessWidget {
  const _SiteLegendDot({
    required this.color,
    required this.filled,
    this.tintFill,
    this.innerDot = false,
    required this.label,
  });

  final Color color;
  final bool filled;
  final Color? tintFill;
  final bool innerDot;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? color : (tintFill ?? Colors.transparent),
            border: Border.all(color: color, width: 1.8),
          ),
          child: innerDot
              ? Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
