// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';

/// Modal bottom sheet for logging or editing a daily subjective [CheckIn].
class CheckInSheet extends StatefulWidget {
  /// Creates a [CheckInSheet] for [dateKey] (`YYYY-MM-DD`).
  const CheckInSheet({
    super.key,
    required this.dateKey,
    this.existingCheckIn,
    this.copy = const StealthCopy(stealthMode: false),
  });

  /// Calendar date formatted as `YYYY-MM-DD`.
  final String dateKey;

  /// Existing check-in row when editing, or `null` for a new entry.
  final CheckIn? existingCheckIn;

  /// Normal vs. stealth label resolver.
  final StealthCopy copy;

  /// Curated default wellness and cycle tags.
  static const List<String> defaultTags = [
    'Steady',
    'Calm',
    'Energized',
    'Fatigue',
    'Headache',
    'Mood dip',
    'Tender',
    'Good sleep',
    'Poor sleep',
  ];

  /// Presents [CheckInSheet] as a Material 3 modal bottom sheet.
  static Future<bool?> show(
    BuildContext context, {
    required String dateKey,
    CheckIn? existingCheckIn,
    required StealthCopy copy,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => CheckInSheet(
        dateKey: dateKey,
        existingCheckIn: existingCheckIn,
        copy: copy,
      ),
    );
  }

  @override
  State<CheckInSheet> createState() => _CheckInSheetState();
}

class _CheckInSheetState extends State<CheckInSheet> {
  final _notesController = TextEditingController();
  final _customTagController = TextEditingController();

  int? _moodScore;
  int? _energyScore;
  late Set<String> _selectedTags;
  late List<String> _availableTags;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingCheckIn;
    _moodScore = existing?.moodScore;
    _energyScore = existing?.energyScore;
    _selectedTags = {...(existing?.tagsJson ?? const <String>[])};
    _availableTags = [
      ...CheckInSheet.defaultTags,
      for (final tag in _selectedTags)
        if (!CheckInSheet.defaultTags.contains(tag)) tag,
    ];
    _notesController.text = existing?.notes ?? '';
  }

  @override
  void dispose() {
    _notesController.dispose();
    _customTagController.dispose();
    super.dispose();
  }

  void _addCustomTag() {
    final trimmed = _customTagController.text.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      if (!_availableTags.contains(trimmed)) {
        _availableTags.add(trimmed);
      }
      _selectedTags.add(trimmed);
      _customTagController.clear();
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await AppScope.of(context).checkInRepository.upsertCheckIn(
      dateKey: widget.dateKey,
      moodScore: _moodScore,
      energyScore: _energyScore,
      tags: _selectedTags.toList(growable: false),
      notes: _notesController.text.trim(),
    );
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete check-in?'),
        content: Text('Remove check-in for ${widget.dateKey}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await AppScope.of(
      context,
    ).checkInRepository.deleteCheckInByDateKey(widget.dateKey);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final isEditing = widget.existingCheckIn != null;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        minChildSize: 0.5,
        maxChildSize: 0.94,
        builder: (context, scrollController) {
          return ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.copy.todayCheckInTitle,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          widget.dateKey,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isEditing)
                    IconButton(
                      key: const Key('delete_check_in_button'),
                      tooltip: 'Delete',
                      onPressed: _delete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: scheme.error,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _ScoreRow(
                label: widget.copy.checkInMoodLabel,
                selected: _moodScore,
                keyPrefix: 'mood_score',
                onSelected: (score) => setState(
                  () => _moodScore = _moodScore == score ? null : score,
                ),
              ),
              const SizedBox(height: 14),
              _ScoreRow(
                label: widget.copy.checkInEnergyLabel,
                selected: _energyScore,
                keyPrefix: 'energy_score',
                onSelected: (score) => setState(
                  () => _energyScore = _energyScore == score ? null : score,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                widget.copy.checkInTagsLabel,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in _availableTags)
                    FilterChip(
                      key: Key('check_in_tag_$tag'),
                      label: Text(tag),
                      selected: _selectedTags.contains(tag),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedTags.add(tag);
                          } else {
                            _selectedTags.remove(tag);
                          }
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('custom_tag_field'),
                      controller: _customTagController,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Add custom tag',
                      ),
                      onSubmitted: (_) => _addCustomTag(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    key: const Key('add_custom_tag_button'),
                    tooltip: 'Add tag',
                    onPressed: _addCustomTag,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('check_in_notes_field'),
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                key: const Key('save_check_in_button'),
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  isEditing ? 'Save Changes' : 'Save Check-In',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    required this.label,
    required this.selected,
    required this.keyPrefix,
    required this.onSelected,
  });

  final String label;
  final int? selected;
  final String keyPrefix;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var score = 1; score <= 5; score++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      key: Key('${keyPrefix}_$score'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onSelected(score),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected == score
                              ? scheme.primaryContainer
                              : scheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected == score
                                ? scheme.primary
                                : scheme.outlineVariant,
                          ),
                        ),
                        child: Text(
                          '$score',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: selected == score
                                ? scheme.onPrimaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
