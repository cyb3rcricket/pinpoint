/// Parenteral administration routes supported for injectable estradiol.
enum AdministrationRoute {
  /// Intramuscular injection (`'im'`).
  im(code: 'im', shortName: 'IM', displayName: 'Intramuscular (IM)'),

  /// Subcutaneous injection (`'subq'`).
  subq(code: 'subq', shortName: 'SubQ', displayName: 'Subcutaneous (SubQ)');

  const AdministrationRoute({
    required this.code,
    required this.shortName,
    required this.displayName,
  });

  /// Stable serialized identifier stored in SQLite and JSON backups.
  final String code;

  /// Compact badge label (`'IM'` or `'SubQ'`).
  final String shortName;

  /// Full human-readable label.
  final String displayName;

  /// Resolves an [AdministrationRoute] from its serialized [code].
  ///
  /// Throws an [ArgumentError] if [code] is unrecognized.
  static AdministrationRoute fromCode(String code) {
    final match = tryFromCode(code);
    if (match == null) {
      throw ArgumentError.value(
        code,
        'code',
        'Unknown AdministrationRoute code.',
      );
    }
    return match;
  }

  /// Resolves an [AdministrationRoute] from [code], or returns `null` if
  /// unrecognized.
  static AdministrationRoute? tryFromCode(String? code) {
    if (code == null) return null;
    for (final route in AdministrationRoute.values) {
      if (route.code == code) return route;
    }
    return null;
  }
}
