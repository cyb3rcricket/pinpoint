// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/models/administration_route.dart';
import 'package:pinpoint/data/models/injection_site.dart';

/// Normalized `(x, y)` coordinates (`0.0 .. 1.0`) for an anatomical zone on the
/// body silhouette canvas.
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

  // Patient-perspective coordinates (Left side of patient drawn on left half of
  // schematic with clear "L" and "R" badges so orientation is unambiguous).
  static const List<_ZoneAnchor> _imAnchors = [
    _ZoneAnchor(
      site: InjectionSite.leftDeltoid,
      nx: 0.23,
      ny: 0.21,
      shortLabel: 'L Arm',
    ),
    _ZoneAnchor(
      site: InjectionSite.rightDeltoid,
      nx: 0.77,
      ny: 0.21,
      shortLabel: 'R Arm',
    ),
    _ZoneAnchor(
      site: InjectionSite.leftVentrogluteal,
      nx: 0.31,
      ny: 0.50,
      shortLabel: 'L Hip',
    ),
    _ZoneAnchor(
      site: InjectionSite.rightVentrogluteal,
      nx: 0.69,
      ny: 0.50,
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
      nx: 0.40,
      ny: 0.40,
      shortLabel: 'L Abdomen',
    ),
    _ZoneAnchor(
      site: InjectionSite.rightAbdomen,
      nx: 0.60,
      ny: 0.40,
      shortLabel: 'R Abdomen',
    ),
    _ZoneAnchor(
      site: InjectionSite.leftGluteSubq,
      nx: 0.28,
      ny: 0.54,
      shortLabel: 'L Flank',
    ),
    _ZoneAnchor(
      site: InjectionSite.rightGluteSubq,
      nx: 0.72,
      ny: 0.54,
      shortLabel: 'R Flank',
    ),
    _ZoneAnchor(
      site: InjectionSite.leftThighSubq,
      nx: 0.35,
      ny: 0.77,
      shortLabel: 'L Thigh',
    ),
    _ZoneAnchor(
      site: InjectionSite.rightThighSubq,
      nx: 0.65,
      ny: 0.77,
      shortLabel: 'R Thigh',
    ),
  ];

  List<_ZoneAnchor> get _activeAnchors =>
      route == AdministrationRoute.im ? _imAnchors : _subqAnchors;

  void _handleCanvasTap(TapUpDetails details, Size size) {
    final tap = details.localPosition;
    _ZoneAnchor? closest;
    var bestDist = 42.0; // generous 42px touch radius

    for (final anchor in _activeAnchors) {
      final pt = Offset(anchor.nx * size.width, anchor.ny * size.height);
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
            height: 210,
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
            anchors: anchors,
            selectedSite: selectedSite,
            previousSite: previousSite,
            recommendedSite: recommendedSite,
            copy: copy,
            onSiteChanged: onSiteChanged,
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            _SiteLegendDot(
              color: scheme.primary,
              filled: true,
              label: 'Selected',
            ),
            const SizedBox(width: 14),
            _SiteLegendDot(
              color: scheme.secondary,
              filled: false,
              label: 'Suggested',
            ),
            const SizedBox(width: 14),
            _SiteLegendDot(
              color: scheme.outline,
              filled: false,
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      key: const Key('stealth_zone_grid'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          for (var i = 0; i < anchors.length; i += 2) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _buildTile(context, anchors[i])),
                if (i + 1 < anchors.length) ...[
                  const SizedBox(width: 8),
                  Expanded(child: _buildTile(context, anchors[i + 1])),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTile(BuildContext context, _ZoneAnchor anchor) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isSelected = anchor.site == selectedSite;
    final isRecommended = anchor.site == recommendedSite;
    final isPrevious = anchor.site == previousSite;

    return InkWell(
      key: Key('site_chip_${anchor.site.code}'),
      borderRadius: BorderRadius.circular(12),
      onTap: () => onSiteChanged(isSelected ? null : anchor.site),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? scheme.primaryContainer
              : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? scheme.primary
                : (isRecommended
                      ? scheme.secondary
                      : (isPrevious ? scheme.outline : scheme.outlineVariant)),
            width: isSelected || isRecommended ? 1.6 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : (isRecommended
                        ? Icons.auto_awesome_rounded
                        : Icons.radio_button_unchecked_rounded),
              size: 16,
              color: isSelected
                  ? scheme.primary
                  : (isRecommended ? scheme.secondary : scheme.outline),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                copy.siteChipLabel(anchor.site),
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? scheme.onPrimaryContainer
                      : scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BodySilhouettePainter extends CustomPainter {
  const _BodySilhouettePainter({
    required this.anchors,
    required this.selectedSite,
    required this.previousSite,
    required this.recommendedSite,
    required this.scheme,
    required this.labelStyle,
  });

  final List<_ZoneAnchor> anchors;
  final InjectionSite? selectedSite;
  final InjectionSite? previousSite;
  final InjectionSite recommendedSite;
  final ColorScheme scheme;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final h = size.height;

    final bodyFill = Paint()
      ..color = scheme.surfaceContainerHighest.withValues(alpha: 0.65)
      ..style = PaintingStyle.fill;
    final bodyStroke = Paint()
      ..color = scheme.outlineVariant
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    // Stylized calm torso + hips + upper legs silhouette.
    // 1. Torso & shoulders
    final torsoRect = RRect.fromRectAndCorners(
      Rect.fromCenter(
        center: Offset(cx, h * 0.34),
        width: size.width * 0.34,
        height: h * 0.42,
      ),
      topLeft: const Radius.circular(28),
      topRight: const Radius.circular(28),
      bottomLeft: const Radius.circular(18),
      bottomRight: const Radius.circular(18),
    );
    // 2. Upper arms
    final leftArm = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * 0.23, h * 0.26),
        width: size.width * 0.09,
        height: h * 0.26,
      ),
      const Radius.circular(16),
    );
    final rightArm = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * 0.77, h * 0.26),
        width: size.width * 0.09,
        height: h * 0.26,
      ),
      const Radius.circular(16),
    );
    // 3. Left & right upper thighs
    final leftThigh = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx - size.width * 0.10, h * 0.75),
        width: size.width * 0.13,
        height: h * 0.38,
      ),
      const Radius.circular(20),
    );
    final rightThigh = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx + size.width * 0.10, h * 0.75),
        width: size.width * 0.13,
        height: h * 0.38,
      ),
      const Radius.circular(20),
    );

    final silhouette = Path()
      ..addRRect(leftArm)
      ..addRRect(rightArm)
      ..addRRect(leftThigh)
      ..addRRect(rightThigh)
      ..addRRect(torsoRect);

    canvas.drawPath(silhouette, bodyFill);
    canvas.drawPath(silhouette, bodyStroke);

    // Subtle L / R orientation badges in top corners.
    _drawText(
      canvas,
      'LEFT',
      Offset(18, 14),
      labelStyle.copyWith(
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
    _drawText(
      canvas,
      'RIGHT',
      Offset(size.width - 52, 14),
      labelStyle.copyWith(
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );

    // Draw interactive anatomical target zones.
    for (final anchor in anchors) {
      final center = Offset(anchor.nx * size.width, anchor.ny * size.height);
      final isSelected = anchor.site == selectedSite;
      final isRecommended = anchor.site == recommendedSite;
      final isPrevious = anchor.site == previousSite;

      if (isRecommended) {
        final haloPaint = Paint()
          ..color = scheme.secondary.withValues(alpha: 0.24)
          ..style = PaintingStyle.fill;
        final haloRing = Paint()
          ..color = scheme.secondary
          ..strokeWidth = 1.8
          ..style = PaintingStyle.stroke;
        canvas.drawCircle(center, 18, haloPaint);
        canvas.drawCircle(center, 18, haloRing);
      }

      if (isSelected) {
        final selectedFill = Paint()
          ..color = scheme.primary
          ..style = PaintingStyle.fill;
        final innerDot = Paint()
          ..color = scheme.onPrimary
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, 13, selectedFill);
        canvas.drawCircle(center, 4.5, innerDot);
      } else if (isPrevious) {
        final prevFill = Paint()
          ..color = scheme.surfaceContainerLow
          ..style = PaintingStyle.fill;
        final prevRing = Paint()
          ..color = scheme.outline
          ..strokeWidth = 2.0
          ..style = PaintingStyle.stroke;
        final prevCore = Paint()
          ..color = scheme.outline
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, 11, prevFill);
        canvas.drawCircle(center, 11, prevRing);
        canvas.drawCircle(center, 3.5, prevCore);
      } else {
        final idleFill = Paint()
          ..color = scheme.surfaceContainerLow
          ..style = PaintingStyle.fill;
        final idleRing = Paint()
          ..color = isRecommended ? scheme.secondary : scheme.outlineVariant
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke;
        canvas.drawCircle(center, 11, idleFill);
        canvas.drawCircle(center, 11, idleRing);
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
    required this.label,
  });

  final Color color;
  final bool filled;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? color : Colors.transparent,
            border: Border.all(color: color, width: 1.8),
          ),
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
