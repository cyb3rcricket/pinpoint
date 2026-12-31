// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $VialsTable extends Vials with TableInfo<$VialsTable, Vial> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VialsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EstradiolEster, String> ester =
      GeneratedColumn<String>(
        'ester',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EstradiolEster>($VialsTable.$converterester);
  static const VerificationMeta _concentrationMgPerMlMeta =
      const VerificationMeta('concentrationMgPerMl');
  @override
  late final GeneratedColumn<double> concentrationMgPerMl =
      GeneratedColumn<double>(
        'concentration_mg_per_ml',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _totalVolumeMlMeta = const VerificationMeta(
    'totalVolumeMl',
  );
  @override
  late final GeneratedColumn<double> totalVolumeMl = GeneratedColumn<double>(
    'total_volume_ml',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _openedAtUtcMsMeta = const VerificationMeta(
    'openedAtUtcMs',
  );
  @override
  late final GeneratedColumn<int> openedAtUtcMs = GeneratedColumn<int>(
    'opened_at_utc_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    label,
    ester,
    concentrationMgPerMl,
    totalVolumeMl,
    openedAtUtcMs,
    isActive,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vials';
  @override
  VerificationContext validateIntegrity(
    Insertable<Vial> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('concentration_mg_per_ml')) {
      context.handle(
        _concentrationMgPerMlMeta,
        concentrationMgPerMl.isAcceptableOrUnknown(
          data['concentration_mg_per_ml']!,
          _concentrationMgPerMlMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_concentrationMgPerMlMeta);
    }
    if (data.containsKey('total_volume_ml')) {
      context.handle(
        _totalVolumeMlMeta,
        totalVolumeMl.isAcceptableOrUnknown(
          data['total_volume_ml']!,
          _totalVolumeMlMeta,
        ),
      );
    }
    if (data.containsKey('opened_at_utc_ms')) {
      context.handle(
        _openedAtUtcMsMeta,
        openedAtUtcMs.isAcceptableOrUnknown(
          data['opened_at_utc_ms']!,
          _openedAtUtcMsMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Vial map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Vial(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      ester: $VialsTable.$converterester.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}ester'],
        )!,
      ),
      concentrationMgPerMl: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}concentration_mg_per_ml'],
      )!,
      totalVolumeMl: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total_volume_ml'],
      ),
      openedAtUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opened_at_utc_ms'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $VialsTable createAlias(String alias) {
    return $VialsTable(attachedDatabase, alias);
  }

  static TypeConverter<EstradiolEster, String> $converterester =
      const EstradiolEsterConverter();
}

class Vial extends DataClass implements Insertable<Vial> {
  /// Auto-incrementing primary key.
  final int id;

  /// User-facing vial label (e.g., `'EEn 40 mg/mL #1'`).
  final String label;

  /// Estradiol ester formulation contained in this vial.
  final EstradiolEster ester;

  /// Concentration in milligrams per milliliter (`mg/mL`).
  final double concentrationMgPerMl;

  /// Optional initial fill volume in milliliters (`mL`).
  final double? totalVolumeMl;

  /// Optional UTC epoch timestamp (`ms`) when the vial was first punctured.
  final int? openedAtUtcMs;

  /// Whether this vial is currently active for quick-logging.
  final bool isActive;
  const Vial({
    required this.id,
    required this.label,
    required this.ester,
    required this.concentrationMgPerMl,
    this.totalVolumeMl,
    this.openedAtUtcMs,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['label'] = Variable<String>(label);
    {
      map['ester'] = Variable<String>($VialsTable.$converterester.toSql(ester));
    }
    map['concentration_mg_per_ml'] = Variable<double>(concentrationMgPerMl);
    if (!nullToAbsent || totalVolumeMl != null) {
      map['total_volume_ml'] = Variable<double>(totalVolumeMl);
    }
    if (!nullToAbsent || openedAtUtcMs != null) {
      map['opened_at_utc_ms'] = Variable<int>(openedAtUtcMs);
    }
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  VialsCompanion toCompanion(bool nullToAbsent) {
    return VialsCompanion(
      id: Value(id),
      label: Value(label),
      ester: Value(ester),
      concentrationMgPerMl: Value(concentrationMgPerMl),
      totalVolumeMl: totalVolumeMl == null && nullToAbsent
          ? const Value.absent()
          : Value(totalVolumeMl),
      openedAtUtcMs: openedAtUtcMs == null && nullToAbsent
          ? const Value.absent()
          : Value(openedAtUtcMs),
      isActive: Value(isActive),
    );
  }

  factory Vial.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Vial(
      id: serializer.fromJson<int>(json['id']),
      label: serializer.fromJson<String>(json['label']),
      ester: serializer.fromJson<EstradiolEster>(json['ester']),
      concentrationMgPerMl: serializer.fromJson<double>(
        json['concentrationMgPerMl'],
      ),
      totalVolumeMl: serializer.fromJson<double?>(json['totalVolumeMl']),
      openedAtUtcMs: serializer.fromJson<int?>(json['openedAtUtcMs']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'label': serializer.toJson<String>(label),
      'ester': serializer.toJson<EstradiolEster>(ester),
      'concentrationMgPerMl': serializer.toJson<double>(concentrationMgPerMl),
      'totalVolumeMl': serializer.toJson<double?>(totalVolumeMl),
      'openedAtUtcMs': serializer.toJson<int?>(openedAtUtcMs),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  Vial copyWith({
    int? id,
    String? label,
    EstradiolEster? ester,
    double? concentrationMgPerMl,
    Value<double?> totalVolumeMl = const Value.absent(),
    Value<int?> openedAtUtcMs = const Value.absent(),
    bool? isActive,
  }) => Vial(
    id: id ?? this.id,
    label: label ?? this.label,
    ester: ester ?? this.ester,
    concentrationMgPerMl: concentrationMgPerMl ?? this.concentrationMgPerMl,
    totalVolumeMl: totalVolumeMl.present
        ? totalVolumeMl.value
        : this.totalVolumeMl,
    openedAtUtcMs: openedAtUtcMs.present
        ? openedAtUtcMs.value
        : this.openedAtUtcMs,
    isActive: isActive ?? this.isActive,
  );
  Vial copyWithCompanion(VialsCompanion data) {
    return Vial(
      id: data.id.present ? data.id.value : this.id,
      label: data.label.present ? data.label.value : this.label,
      ester: data.ester.present ? data.ester.value : this.ester,
      concentrationMgPerMl: data.concentrationMgPerMl.present
          ? data.concentrationMgPerMl.value
          : this.concentrationMgPerMl,
      totalVolumeMl: data.totalVolumeMl.present
          ? data.totalVolumeMl.value
          : this.totalVolumeMl,
      openedAtUtcMs: data.openedAtUtcMs.present
          ? data.openedAtUtcMs.value
          : this.openedAtUtcMs,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Vial(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('ester: $ester, ')
          ..write('concentrationMgPerMl: $concentrationMgPerMl, ')
          ..write('totalVolumeMl: $totalVolumeMl, ')
          ..write('openedAtUtcMs: $openedAtUtcMs, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    label,
    ester,
    concentrationMgPerMl,
    totalVolumeMl,
    openedAtUtcMs,
    isActive,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Vial &&
          other.id == this.id &&
          other.label == this.label &&
          other.ester == this.ester &&
          other.concentrationMgPerMl == this.concentrationMgPerMl &&
          other.totalVolumeMl == this.totalVolumeMl &&
          other.openedAtUtcMs == this.openedAtUtcMs &&
          other.isActive == this.isActive);
}

class VialsCompanion extends UpdateCompanion<Vial> {
  final Value<int> id;
  final Value<String> label;
  final Value<EstradiolEster> ester;
  final Value<double> concentrationMgPerMl;
  final Value<double?> totalVolumeMl;
  final Value<int?> openedAtUtcMs;
  final Value<bool> isActive;
  const VialsCompanion({
    this.id = const Value.absent(),
    this.label = const Value.absent(),
    this.ester = const Value.absent(),
    this.concentrationMgPerMl = const Value.absent(),
    this.totalVolumeMl = const Value.absent(),
    this.openedAtUtcMs = const Value.absent(),
    this.isActive = const Value.absent(),
  });
  VialsCompanion.insert({
    this.id = const Value.absent(),
    required String label,
    required EstradiolEster ester,
    required double concentrationMgPerMl,
    this.totalVolumeMl = const Value.absent(),
    this.openedAtUtcMs = const Value.absent(),
    this.isActive = const Value.absent(),
  }) : label = Value(label),
       ester = Value(ester),
       concentrationMgPerMl = Value(concentrationMgPerMl);
  static Insertable<Vial> custom({
    Expression<int>? id,
    Expression<String>? label,
    Expression<String>? ester,
    Expression<double>? concentrationMgPerMl,
    Expression<double>? totalVolumeMl,
    Expression<int>? openedAtUtcMs,
    Expression<bool>? isActive,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (label != null) 'label': label,
      if (ester != null) 'ester': ester,
      if (concentrationMgPerMl != null)
        'concentration_mg_per_ml': concentrationMgPerMl,
      if (totalVolumeMl != null) 'total_volume_ml': totalVolumeMl,
      if (openedAtUtcMs != null) 'opened_at_utc_ms': openedAtUtcMs,
      if (isActive != null) 'is_active': isActive,
    });
  }

  VialsCompanion copyWith({
    Value<int>? id,
    Value<String>? label,
    Value<EstradiolEster>? ester,
    Value<double>? concentrationMgPerMl,
    Value<double?>? totalVolumeMl,
    Value<int?>? openedAtUtcMs,
    Value<bool>? isActive,
  }) {
    return VialsCompanion(
      id: id ?? this.id,
      label: label ?? this.label,
      ester: ester ?? this.ester,
      concentrationMgPerMl: concentrationMgPerMl ?? this.concentrationMgPerMl,
      totalVolumeMl: totalVolumeMl ?? this.totalVolumeMl,
      openedAtUtcMs: openedAtUtcMs ?? this.openedAtUtcMs,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (ester.present) {
      map['ester'] = Variable<String>(
        $VialsTable.$converterester.toSql(ester.value),
      );
    }
    if (concentrationMgPerMl.present) {
      map['concentration_mg_per_ml'] = Variable<double>(
        concentrationMgPerMl.value,
      );
    }
    if (totalVolumeMl.present) {
      map['total_volume_ml'] = Variable<double>(totalVolumeMl.value);
    }
    if (openedAtUtcMs.present) {
      map['opened_at_utc_ms'] = Variable<int>(openedAtUtcMs.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VialsCompanion(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('ester: $ester, ')
          ..write('concentrationMgPerMl: $concentrationMgPerMl, ')
          ..write('totalVolumeMl: $totalVolumeMl, ')
          ..write('openedAtUtcMs: $openedAtUtcMs, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }
}

class $InjectionsTable extends Injections
    with TableInfo<$InjectionsTable, Injection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InjectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _timestampUtcMsMeta = const VerificationMeta(
    'timestampUtcMs',
  );
  @override
  late final GeneratedColumn<int> timestampUtcMs = GeneratedColumn<int>(
    'timestamp_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EstradiolEster, String> ester =
      GeneratedColumn<String>(
        'ester',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EstradiolEster>($InjectionsTable.$converterester);
  static const VerificationMeta _doseMgMeta = const VerificationMeta('doseMg');
  @override
  late final GeneratedColumn<double> doseMg = GeneratedColumn<double>(
    'dose_mg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _drawnMlMeta = const VerificationMeta(
    'drawnMl',
  );
  @override
  late final GeneratedColumn<double> drawnMl = GeneratedColumn<double>(
    'drawn_ml',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _vialIdMeta = const VerificationMeta('vialId');
  @override
  late final GeneratedColumn<int> vialId = GeneratedColumn<int>(
    'vial_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES vials (id) ON DELETE SET NULL',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<AdministrationRoute, String>
  route = GeneratedColumn<String>(
    'route',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<AdministrationRoute>($InjectionsTable.$converterroute);
  @override
  late final GeneratedColumnWithTypeConverter<InjectionSite?, String>
  injectionSite = GeneratedColumn<String>(
    'injection_site',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<InjectionSite?>($InjectionsTable.$converterinjectionSiten);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _createdAtUtcMsMeta = const VerificationMeta(
    'createdAtUtcMs',
  );
  @override
  late final GeneratedColumn<int> createdAtUtcMs = GeneratedColumn<int>(
    'created_at_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    timestampUtcMs,
    ester,
    doseMg,
    drawnMl,
    vialId,
    route,
    injectionSite,
    notes,
    createdAtUtcMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'injections';
  @override
  VerificationContext validateIntegrity(
    Insertable<Injection> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('timestamp_utc_ms')) {
      context.handle(
        _timestampUtcMsMeta,
        timestampUtcMs.isAcceptableOrUnknown(
          data['timestamp_utc_ms']!,
          _timestampUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_timestampUtcMsMeta);
    }
    if (data.containsKey('dose_mg')) {
      context.handle(
        _doseMgMeta,
        doseMg.isAcceptableOrUnknown(data['dose_mg']!, _doseMgMeta),
      );
    } else if (isInserting) {
      context.missing(_doseMgMeta);
    }
    if (data.containsKey('drawn_ml')) {
      context.handle(
        _drawnMlMeta,
        drawnMl.isAcceptableOrUnknown(data['drawn_ml']!, _drawnMlMeta),
      );
    }
    if (data.containsKey('vial_id')) {
      context.handle(
        _vialIdMeta,
        vialId.isAcceptableOrUnknown(data['vial_id']!, _vialIdMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('created_at_utc_ms')) {
      context.handle(
        _createdAtUtcMsMeta,
        createdAtUtcMs.isAcceptableOrUnknown(
          data['created_at_utc_ms']!,
          _createdAtUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtUtcMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Injection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Injection(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      timestampUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}timestamp_utc_ms'],
      )!,
      ester: $InjectionsTable.$converterester.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}ester'],
        )!,
      ),
      doseMg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}dose_mg'],
      )!,
      drawnMl: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}drawn_ml'],
      ),
      vialId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vial_id'],
      ),
      route: $InjectionsTable.$converterroute.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}route'],
        )!,
      ),
      injectionSite: $InjectionsTable.$converterinjectionSiten.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}injection_site'],
        ),
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      createdAtUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_utc_ms'],
      )!,
    );
  }

  @override
  $InjectionsTable createAlias(String alias) {
    return $InjectionsTable(attachedDatabase, alias);
  }

  static TypeConverter<EstradiolEster, String> $converterester =
      const EstradiolEsterConverter();
  static TypeConverter<AdministrationRoute, String> $converterroute =
      const AdministrationRouteConverter();
  static TypeConverter<InjectionSite, String> $converterinjectionSite =
      const InjectionSiteConverter();
  static TypeConverter<InjectionSite?, String?> $converterinjectionSiten =
      NullAwareTypeConverter.wrap($converterinjectionSite);
}

class Injection extends DataClass implements Insertable<Injection> {
  /// Auto-incrementing primary key.
  final int id;

  /// Administration timestamp in UTC epoch milliseconds (`ms`).
  final int timestampUtcMs;

  /// Snapshotted estradiol ester formulation administered.
  final EstradiolEster ester;

  /// Snapshotted administered ester dose in milligrams (`mg`).
  final double doseMg;

  /// Optional syringe volume drawn in milliliters (`mL`).
  final double? drawnMl;

  /// Optional foreign key referencing [Vials.id] (`ON DELETE SET NULL`).
  final int? vialId;

  /// Parenteral administration route (`im` or `subq`).
  final AdministrationRoute route;

  /// Optional anatomical injection site (nullable for historical backfills).
  final InjectionSite? injectionSite;

  /// Free-text user notes.
  final String notes;

  /// Record creation timestamp in UTC epoch milliseconds (`ms`).
  final int createdAtUtcMs;
  const Injection({
    required this.id,
    required this.timestampUtcMs,
    required this.ester,
    required this.doseMg,
    this.drawnMl,
    this.vialId,
    required this.route,
    this.injectionSite,
    required this.notes,
    required this.createdAtUtcMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['timestamp_utc_ms'] = Variable<int>(timestampUtcMs);
    {
      map['ester'] = Variable<String>(
        $InjectionsTable.$converterester.toSql(ester),
      );
    }
    map['dose_mg'] = Variable<double>(doseMg);
    if (!nullToAbsent || drawnMl != null) {
      map['drawn_ml'] = Variable<double>(drawnMl);
    }
    if (!nullToAbsent || vialId != null) {
      map['vial_id'] = Variable<int>(vialId);
    }
    {
      map['route'] = Variable<String>(
        $InjectionsTable.$converterroute.toSql(route),
      );
    }
    if (!nullToAbsent || injectionSite != null) {
      map['injection_site'] = Variable<String>(
        $InjectionsTable.$converterinjectionSiten.toSql(injectionSite),
      );
    }
    map['notes'] = Variable<String>(notes);
    map['created_at_utc_ms'] = Variable<int>(createdAtUtcMs);
    return map;
  }

  InjectionsCompanion toCompanion(bool nullToAbsent) {
    return InjectionsCompanion(
      id: Value(id),
      timestampUtcMs: Value(timestampUtcMs),
      ester: Value(ester),
      doseMg: Value(doseMg),
      drawnMl: drawnMl == null && nullToAbsent
          ? const Value.absent()
          : Value(drawnMl),
      vialId: vialId == null && nullToAbsent
          ? const Value.absent()
          : Value(vialId),
      route: Value(route),
      injectionSite: injectionSite == null && nullToAbsent
          ? const Value.absent()
          : Value(injectionSite),
      notes: Value(notes),
      createdAtUtcMs: Value(createdAtUtcMs),
    );
  }

  factory Injection.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Injection(
      id: serializer.fromJson<int>(json['id']),
      timestampUtcMs: serializer.fromJson<int>(json['timestampUtcMs']),
      ester: serializer.fromJson<EstradiolEster>(json['ester']),
      doseMg: serializer.fromJson<double>(json['doseMg']),
      drawnMl: serializer.fromJson<double?>(json['drawnMl']),
      vialId: serializer.fromJson<int?>(json['vialId']),
      route: serializer.fromJson<AdministrationRoute>(json['route']),
      injectionSite: serializer.fromJson<InjectionSite?>(json['injectionSite']),
      notes: serializer.fromJson<String>(json['notes']),
      createdAtUtcMs: serializer.fromJson<int>(json['createdAtUtcMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'timestampUtcMs': serializer.toJson<int>(timestampUtcMs),
      'ester': serializer.toJson<EstradiolEster>(ester),
      'doseMg': serializer.toJson<double>(doseMg),
      'drawnMl': serializer.toJson<double?>(drawnMl),
      'vialId': serializer.toJson<int?>(vialId),
      'route': serializer.toJson<AdministrationRoute>(route),
      'injectionSite': serializer.toJson<InjectionSite?>(injectionSite),
      'notes': serializer.toJson<String>(notes),
      'createdAtUtcMs': serializer.toJson<int>(createdAtUtcMs),
    };
  }

  Injection copyWith({
    int? id,
    int? timestampUtcMs,
    EstradiolEster? ester,
    double? doseMg,
    Value<double?> drawnMl = const Value.absent(),
    Value<int?> vialId = const Value.absent(),
    AdministrationRoute? route,
    Value<InjectionSite?> injectionSite = const Value.absent(),
    String? notes,
    int? createdAtUtcMs,
  }) => Injection(
    id: id ?? this.id,
    timestampUtcMs: timestampUtcMs ?? this.timestampUtcMs,
    ester: ester ?? this.ester,
    doseMg: doseMg ?? this.doseMg,
    drawnMl: drawnMl.present ? drawnMl.value : this.drawnMl,
    vialId: vialId.present ? vialId.value : this.vialId,
    route: route ?? this.route,
    injectionSite: injectionSite.present
        ? injectionSite.value
        : this.injectionSite,
    notes: notes ?? this.notes,
    createdAtUtcMs: createdAtUtcMs ?? this.createdAtUtcMs,
  );
  Injection copyWithCompanion(InjectionsCompanion data) {
    return Injection(
      id: data.id.present ? data.id.value : this.id,
      timestampUtcMs: data.timestampUtcMs.present
          ? data.timestampUtcMs.value
          : this.timestampUtcMs,
      ester: data.ester.present ? data.ester.value : this.ester,
      doseMg: data.doseMg.present ? data.doseMg.value : this.doseMg,
      drawnMl: data.drawnMl.present ? data.drawnMl.value : this.drawnMl,
      vialId: data.vialId.present ? data.vialId.value : this.vialId,
      route: data.route.present ? data.route.value : this.route,
      injectionSite: data.injectionSite.present
          ? data.injectionSite.value
          : this.injectionSite,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAtUtcMs: data.createdAtUtcMs.present
          ? data.createdAtUtcMs.value
          : this.createdAtUtcMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Injection(')
          ..write('id: $id, ')
          ..write('timestampUtcMs: $timestampUtcMs, ')
          ..write('ester: $ester, ')
          ..write('doseMg: $doseMg, ')
          ..write('drawnMl: $drawnMl, ')
          ..write('vialId: $vialId, ')
          ..write('route: $route, ')
          ..write('injectionSite: $injectionSite, ')
          ..write('notes: $notes, ')
          ..write('createdAtUtcMs: $createdAtUtcMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    timestampUtcMs,
    ester,
    doseMg,
    drawnMl,
    vialId,
    route,
    injectionSite,
    notes,
    createdAtUtcMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Injection &&
          other.id == this.id &&
          other.timestampUtcMs == this.timestampUtcMs &&
          other.ester == this.ester &&
          other.doseMg == this.doseMg &&
          other.drawnMl == this.drawnMl &&
          other.vialId == this.vialId &&
          other.route == this.route &&
          other.injectionSite == this.injectionSite &&
          other.notes == this.notes &&
          other.createdAtUtcMs == this.createdAtUtcMs);
}

class InjectionsCompanion extends UpdateCompanion<Injection> {
  final Value<int> id;
  final Value<int> timestampUtcMs;
  final Value<EstradiolEster> ester;
  final Value<double> doseMg;
  final Value<double?> drawnMl;
  final Value<int?> vialId;
  final Value<AdministrationRoute> route;
  final Value<InjectionSite?> injectionSite;
  final Value<String> notes;
  final Value<int> createdAtUtcMs;
  const InjectionsCompanion({
    this.id = const Value.absent(),
    this.timestampUtcMs = const Value.absent(),
    this.ester = const Value.absent(),
    this.doseMg = const Value.absent(),
    this.drawnMl = const Value.absent(),
    this.vialId = const Value.absent(),
    this.route = const Value.absent(),
    this.injectionSite = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAtUtcMs = const Value.absent(),
  });
  InjectionsCompanion.insert({
    this.id = const Value.absent(),
    required int timestampUtcMs,
    required EstradiolEster ester,
    required double doseMg,
    this.drawnMl = const Value.absent(),
    this.vialId = const Value.absent(),
    required AdministrationRoute route,
    this.injectionSite = const Value.absent(),
    this.notes = const Value.absent(),
    required int createdAtUtcMs,
  }) : timestampUtcMs = Value(timestampUtcMs),
       ester = Value(ester),
       doseMg = Value(doseMg),
       route = Value(route),
       createdAtUtcMs = Value(createdAtUtcMs);
  static Insertable<Injection> custom({
    Expression<int>? id,
    Expression<int>? timestampUtcMs,
    Expression<String>? ester,
    Expression<double>? doseMg,
    Expression<double>? drawnMl,
    Expression<int>? vialId,
    Expression<String>? route,
    Expression<String>? injectionSite,
    Expression<String>? notes,
    Expression<int>? createdAtUtcMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (timestampUtcMs != null) 'timestamp_utc_ms': timestampUtcMs,
      if (ester != null) 'ester': ester,
      if (doseMg != null) 'dose_mg': doseMg,
      if (drawnMl != null) 'drawn_ml': drawnMl,
      if (vialId != null) 'vial_id': vialId,
      if (route != null) 'route': route,
      if (injectionSite != null) 'injection_site': injectionSite,
      if (notes != null) 'notes': notes,
      if (createdAtUtcMs != null) 'created_at_utc_ms': createdAtUtcMs,
    });
  }

  InjectionsCompanion copyWith({
    Value<int>? id,
    Value<int>? timestampUtcMs,
    Value<EstradiolEster>? ester,
    Value<double>? doseMg,
    Value<double?>? drawnMl,
    Value<int?>? vialId,
    Value<AdministrationRoute>? route,
    Value<InjectionSite?>? injectionSite,
    Value<String>? notes,
    Value<int>? createdAtUtcMs,
  }) {
    return InjectionsCompanion(
      id: id ?? this.id,
      timestampUtcMs: timestampUtcMs ?? this.timestampUtcMs,
      ester: ester ?? this.ester,
      doseMg: doseMg ?? this.doseMg,
      drawnMl: drawnMl ?? this.drawnMl,
      vialId: vialId ?? this.vialId,
      route: route ?? this.route,
      injectionSite: injectionSite ?? this.injectionSite,
      notes: notes ?? this.notes,
      createdAtUtcMs: createdAtUtcMs ?? this.createdAtUtcMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (timestampUtcMs.present) {
      map['timestamp_utc_ms'] = Variable<int>(timestampUtcMs.value);
    }
    if (ester.present) {
      map['ester'] = Variable<String>(
        $InjectionsTable.$converterester.toSql(ester.value),
      );
    }
    if (doseMg.present) {
      map['dose_mg'] = Variable<double>(doseMg.value);
    }
    if (drawnMl.present) {
      map['drawn_ml'] = Variable<double>(drawnMl.value);
    }
    if (vialId.present) {
      map['vial_id'] = Variable<int>(vialId.value);
    }
    if (route.present) {
      map['route'] = Variable<String>(
        $InjectionsTable.$converterroute.toSql(route.value),
      );
    }
    if (injectionSite.present) {
      map['injection_site'] = Variable<String>(
        $InjectionsTable.$converterinjectionSiten.toSql(injectionSite.value),
      );
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAtUtcMs.present) {
      map['created_at_utc_ms'] = Variable<int>(createdAtUtcMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InjectionsCompanion(')
          ..write('id: $id, ')
          ..write('timestampUtcMs: $timestampUtcMs, ')
          ..write('ester: $ester, ')
          ..write('doseMg: $doseMg, ')
          ..write('drawnMl: $drawnMl, ')
          ..write('vialId: $vialId, ')
          ..write('route: $route, ')
          ..write('injectionSite: $injectionSite, ')
          ..write('notes: $notes, ')
          ..write('createdAtUtcMs: $createdAtUtcMs')
          ..write(')'))
        .toString();
  }
}

class $LabResultsTable extends LabResults
    with TableInfo<$LabResultsTable, LabResult> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LabResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _drawnAtUtcMsMeta = const VerificationMeta(
    'drawnAtUtcMs',
  );
  @override
  late final GeneratedColumn<int> drawnAtUtcMs = GeneratedColumn<int>(
    'drawn_at_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _estradiolPgMlMeta = const VerificationMeta(
    'estradiolPgMl',
  );
  @override
  late final GeneratedColumn<double> estradiolPgMl = GeneratedColumn<double>(
    'estradiol_pg_ml',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _testosteroneNgDlMeta = const VerificationMeta(
    'testosteroneNgDl',
  );
  @override
  late final GeneratedColumn<double> testosteroneNgDl = GeneratedColumn<double>(
    'testosterone_ng_dl',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isTroughDrawMeta = const VerificationMeta(
    'isTroughDraw',
  );
  @override
  late final GeneratedColumn<bool> isTroughDraw = GeneratedColumn<bool>(
    'is_trough_draw',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_trough_draw" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    drawnAtUtcMs,
    estradiolPgMl,
    testosteroneNgDl,
    isTroughDraw,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lab_results';
  @override
  VerificationContext validateIntegrity(
    Insertable<LabResult> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('drawn_at_utc_ms')) {
      context.handle(
        _drawnAtUtcMsMeta,
        drawnAtUtcMs.isAcceptableOrUnknown(
          data['drawn_at_utc_ms']!,
          _drawnAtUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_drawnAtUtcMsMeta);
    }
    if (data.containsKey('estradiol_pg_ml')) {
      context.handle(
        _estradiolPgMlMeta,
        estradiolPgMl.isAcceptableOrUnknown(
          data['estradiol_pg_ml']!,
          _estradiolPgMlMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_estradiolPgMlMeta);
    }
    if (data.containsKey('testosterone_ng_dl')) {
      context.handle(
        _testosteroneNgDlMeta,
        testosteroneNgDl.isAcceptableOrUnknown(
          data['testosterone_ng_dl']!,
          _testosteroneNgDlMeta,
        ),
      );
    }
    if (data.containsKey('is_trough_draw')) {
      context.handle(
        _isTroughDrawMeta,
        isTroughDraw.isAcceptableOrUnknown(
          data['is_trough_draw']!,
          _isTroughDrawMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LabResult map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LabResult(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      drawnAtUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}drawn_at_utc_ms'],
      )!,
      estradiolPgMl: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}estradiol_pg_ml'],
      )!,
      testosteroneNgDl: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}testosterone_ng_dl'],
      ),
      isTroughDraw: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_trough_draw'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
    );
  }

  @override
  $LabResultsTable createAlias(String alias) {
    return $LabResultsTable(attachedDatabase, alias);
  }
}

class LabResult extends DataClass implements Insertable<LabResult> {
  /// Auto-incrementing primary key.
  final int id;

  /// Venipuncture timestamp in UTC epoch milliseconds (`ms`).
  final int drawnAtUtcMs;

  /// Measured serum 17β-estradiol stored canonically in `pg/mL`.
  final double estradiolPgMl;

  /// Optional measured total testosterone stored in `ng/dL`.
  final double? testosteroneNgDl;

  /// Whether the blood sample was drawn near cycle trough.
  final bool isTroughDraw;

  /// Free-text lab or assay notes.
  final String notes;
  const LabResult({
    required this.id,
    required this.drawnAtUtcMs,
    required this.estradiolPgMl,
    this.testosteroneNgDl,
    required this.isTroughDraw,
    required this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['drawn_at_utc_ms'] = Variable<int>(drawnAtUtcMs);
    map['estradiol_pg_ml'] = Variable<double>(estradiolPgMl);
    if (!nullToAbsent || testosteroneNgDl != null) {
      map['testosterone_ng_dl'] = Variable<double>(testosteroneNgDl);
    }
    map['is_trough_draw'] = Variable<bool>(isTroughDraw);
    map['notes'] = Variable<String>(notes);
    return map;
  }

  LabResultsCompanion toCompanion(bool nullToAbsent) {
    return LabResultsCompanion(
      id: Value(id),
      drawnAtUtcMs: Value(drawnAtUtcMs),
      estradiolPgMl: Value(estradiolPgMl),
      testosteroneNgDl: testosteroneNgDl == null && nullToAbsent
          ? const Value.absent()
          : Value(testosteroneNgDl),
      isTroughDraw: Value(isTroughDraw),
      notes: Value(notes),
    );
  }

  factory LabResult.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LabResult(
      id: serializer.fromJson<int>(json['id']),
      drawnAtUtcMs: serializer.fromJson<int>(json['drawnAtUtcMs']),
      estradiolPgMl: serializer.fromJson<double>(json['estradiolPgMl']),
      testosteroneNgDl: serializer.fromJson<double?>(json['testosteroneNgDl']),
      isTroughDraw: serializer.fromJson<bool>(json['isTroughDraw']),
      notes: serializer.fromJson<String>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'drawnAtUtcMs': serializer.toJson<int>(drawnAtUtcMs),
      'estradiolPgMl': serializer.toJson<double>(estradiolPgMl),
      'testosteroneNgDl': serializer.toJson<double?>(testosteroneNgDl),
      'isTroughDraw': serializer.toJson<bool>(isTroughDraw),
      'notes': serializer.toJson<String>(notes),
    };
  }

  LabResult copyWith({
    int? id,
    int? drawnAtUtcMs,
    double? estradiolPgMl,
    Value<double?> testosteroneNgDl = const Value.absent(),
    bool? isTroughDraw,
    String? notes,
  }) => LabResult(
    id: id ?? this.id,
    drawnAtUtcMs: drawnAtUtcMs ?? this.drawnAtUtcMs,
    estradiolPgMl: estradiolPgMl ?? this.estradiolPgMl,
    testosteroneNgDl: testosteroneNgDl.present
        ? testosteroneNgDl.value
        : this.testosteroneNgDl,
    isTroughDraw: isTroughDraw ?? this.isTroughDraw,
    notes: notes ?? this.notes,
  );
  LabResult copyWithCompanion(LabResultsCompanion data) {
    return LabResult(
      id: data.id.present ? data.id.value : this.id,
      drawnAtUtcMs: data.drawnAtUtcMs.present
          ? data.drawnAtUtcMs.value
          : this.drawnAtUtcMs,
      estradiolPgMl: data.estradiolPgMl.present
          ? data.estradiolPgMl.value
          : this.estradiolPgMl,
      testosteroneNgDl: data.testosteroneNgDl.present
          ? data.testosteroneNgDl.value
          : this.testosteroneNgDl,
      isTroughDraw: data.isTroughDraw.present
          ? data.isTroughDraw.value
          : this.isTroughDraw,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LabResult(')
          ..write('id: $id, ')
          ..write('drawnAtUtcMs: $drawnAtUtcMs, ')
          ..write('estradiolPgMl: $estradiolPgMl, ')
          ..write('testosteroneNgDl: $testosteroneNgDl, ')
          ..write('isTroughDraw: $isTroughDraw, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    drawnAtUtcMs,
    estradiolPgMl,
    testosteroneNgDl,
    isTroughDraw,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LabResult &&
          other.id == this.id &&
          other.drawnAtUtcMs == this.drawnAtUtcMs &&
          other.estradiolPgMl == this.estradiolPgMl &&
          other.testosteroneNgDl == this.testosteroneNgDl &&
          other.isTroughDraw == this.isTroughDraw &&
          other.notes == this.notes);
}

class LabResultsCompanion extends UpdateCompanion<LabResult> {
  final Value<int> id;
  final Value<int> drawnAtUtcMs;
  final Value<double> estradiolPgMl;
  final Value<double?> testosteroneNgDl;
  final Value<bool> isTroughDraw;
  final Value<String> notes;
  const LabResultsCompanion({
    this.id = const Value.absent(),
    this.drawnAtUtcMs = const Value.absent(),
    this.estradiolPgMl = const Value.absent(),
    this.testosteroneNgDl = const Value.absent(),
    this.isTroughDraw = const Value.absent(),
    this.notes = const Value.absent(),
  });
  LabResultsCompanion.insert({
    this.id = const Value.absent(),
    required int drawnAtUtcMs,
    required double estradiolPgMl,
    this.testosteroneNgDl = const Value.absent(),
    this.isTroughDraw = const Value.absent(),
    this.notes = const Value.absent(),
  }) : drawnAtUtcMs = Value(drawnAtUtcMs),
       estradiolPgMl = Value(estradiolPgMl);
  static Insertable<LabResult> custom({
    Expression<int>? id,
    Expression<int>? drawnAtUtcMs,
    Expression<double>? estradiolPgMl,
    Expression<double>? testosteroneNgDl,
    Expression<bool>? isTroughDraw,
    Expression<String>? notes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (drawnAtUtcMs != null) 'drawn_at_utc_ms': drawnAtUtcMs,
      if (estradiolPgMl != null) 'estradiol_pg_ml': estradiolPgMl,
      if (testosteroneNgDl != null) 'testosterone_ng_dl': testosteroneNgDl,
      if (isTroughDraw != null) 'is_trough_draw': isTroughDraw,
      if (notes != null) 'notes': notes,
    });
  }

  LabResultsCompanion copyWith({
    Value<int>? id,
    Value<int>? drawnAtUtcMs,
    Value<double>? estradiolPgMl,
    Value<double?>? testosteroneNgDl,
    Value<bool>? isTroughDraw,
    Value<String>? notes,
  }) {
    return LabResultsCompanion(
      id: id ?? this.id,
      drawnAtUtcMs: drawnAtUtcMs ?? this.drawnAtUtcMs,
      estradiolPgMl: estradiolPgMl ?? this.estradiolPgMl,
      testosteroneNgDl: testosteroneNgDl ?? this.testosteroneNgDl,
      isTroughDraw: isTroughDraw ?? this.isTroughDraw,
      notes: notes ?? this.notes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (drawnAtUtcMs.present) {
      map['drawn_at_utc_ms'] = Variable<int>(drawnAtUtcMs.value);
    }
    if (estradiolPgMl.present) {
      map['estradiol_pg_ml'] = Variable<double>(estradiolPgMl.value);
    }
    if (testosteroneNgDl.present) {
      map['testosterone_ng_dl'] = Variable<double>(testosteroneNgDl.value);
    }
    if (isTroughDraw.present) {
      map['is_trough_draw'] = Variable<bool>(isTroughDraw.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LabResultsCompanion(')
          ..write('id: $id, ')
          ..write('drawnAtUtcMs: $drawnAtUtcMs, ')
          ..write('estradiolPgMl: $estradiolPgMl, ')
          ..write('testosteroneNgDl: $testosteroneNgDl, ')
          ..write('isTroughDraw: $isTroughDraw, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }
}

class $CheckInsTable extends CheckIns with TableInfo<$CheckInsTable, CheckIn> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CheckInsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _dateKeyMeta = const VerificationMeta(
    'dateKey',
  );
  @override
  late final GeneratedColumn<String> dateKey = GeneratedColumn<String>(
    'date_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _moodScoreMeta = const VerificationMeta(
    'moodScore',
  );
  @override
  late final GeneratedColumn<int> moodScore = GeneratedColumn<int>(
    'mood_score',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _energyScoreMeta = const VerificationMeta(
    'energyScore',
  );
  @override
  late final GeneratedColumn<int> energyScore = GeneratedColumn<int>(
    'energy_score',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> tagsJson =
      GeneratedColumn<String>(
        'tags_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<String>>($CheckInsTable.$convertertagsJson);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    dateKey,
    moodScore,
    energyScore,
    tagsJson,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'check_ins';
  @override
  VerificationContext validateIntegrity(
    Insertable<CheckIn> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('date_key')) {
      context.handle(
        _dateKeyMeta,
        dateKey.isAcceptableOrUnknown(data['date_key']!, _dateKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dateKeyMeta);
    }
    if (data.containsKey('mood_score')) {
      context.handle(
        _moodScoreMeta,
        moodScore.isAcceptableOrUnknown(data['mood_score']!, _moodScoreMeta),
      );
    }
    if (data.containsKey('energy_score')) {
      context.handle(
        _energyScoreMeta,
        energyScore.isAcceptableOrUnknown(
          data['energy_score']!,
          _energyScoreMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CheckIn map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CheckIn(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      dateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_key'],
      )!,
      moodScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mood_score'],
      ),
      energyScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}energy_score'],
      ),
      tagsJson: $CheckInsTable.$convertertagsJson.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}tags_json'],
        )!,
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
    );
  }

  @override
  $CheckInsTable createAlias(String alias) {
    return $CheckInsTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $convertertagsJson =
      const StringListJsonConverter();
}

class CheckIn extends DataClass implements Insertable<CheckIn> {
  /// Auto-incrementing primary key.
  final int id;

  /// Calendar date key (`YYYY-MM-DD`, unique).
  final String dateKey;

  /// Optional subjective mood rating (`1..5`).
  final int? moodScore;

  /// Optional subjective energy rating (`1..5`).
  final int? energyScore;

  /// Symptom or context tags stored as a JSON string array.
  final List<String> tagsJson;

  /// Free-text daily notes.
  final String notes;
  const CheckIn({
    required this.id,
    required this.dateKey,
    this.moodScore,
    this.energyScore,
    required this.tagsJson,
    required this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['date_key'] = Variable<String>(dateKey);
    if (!nullToAbsent || moodScore != null) {
      map['mood_score'] = Variable<int>(moodScore);
    }
    if (!nullToAbsent || energyScore != null) {
      map['energy_score'] = Variable<int>(energyScore);
    }
    {
      map['tags_json'] = Variable<String>(
        $CheckInsTable.$convertertagsJson.toSql(tagsJson),
      );
    }
    map['notes'] = Variable<String>(notes);
    return map;
  }

  CheckInsCompanion toCompanion(bool nullToAbsent) {
    return CheckInsCompanion(
      id: Value(id),
      dateKey: Value(dateKey),
      moodScore: moodScore == null && nullToAbsent
          ? const Value.absent()
          : Value(moodScore),
      energyScore: energyScore == null && nullToAbsent
          ? const Value.absent()
          : Value(energyScore),
      tagsJson: Value(tagsJson),
      notes: Value(notes),
    );
  }

  factory CheckIn.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CheckIn(
      id: serializer.fromJson<int>(json['id']),
      dateKey: serializer.fromJson<String>(json['dateKey']),
      moodScore: serializer.fromJson<int?>(json['moodScore']),
      energyScore: serializer.fromJson<int?>(json['energyScore']),
      tagsJson: serializer.fromJson<List<String>>(json['tagsJson']),
      notes: serializer.fromJson<String>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'dateKey': serializer.toJson<String>(dateKey),
      'moodScore': serializer.toJson<int?>(moodScore),
      'energyScore': serializer.toJson<int?>(energyScore),
      'tagsJson': serializer.toJson<List<String>>(tagsJson),
      'notes': serializer.toJson<String>(notes),
    };
  }

  CheckIn copyWith({
    int? id,
    String? dateKey,
    Value<int?> moodScore = const Value.absent(),
    Value<int?> energyScore = const Value.absent(),
    List<String>? tagsJson,
    String? notes,
  }) => CheckIn(
    id: id ?? this.id,
    dateKey: dateKey ?? this.dateKey,
    moodScore: moodScore.present ? moodScore.value : this.moodScore,
    energyScore: energyScore.present ? energyScore.value : this.energyScore,
    tagsJson: tagsJson ?? this.tagsJson,
    notes: notes ?? this.notes,
  );
  CheckIn copyWithCompanion(CheckInsCompanion data) {
    return CheckIn(
      id: data.id.present ? data.id.value : this.id,
      dateKey: data.dateKey.present ? data.dateKey.value : this.dateKey,
      moodScore: data.moodScore.present ? data.moodScore.value : this.moodScore,
      energyScore: data.energyScore.present
          ? data.energyScore.value
          : this.energyScore,
      tagsJson: data.tagsJson.present ? data.tagsJson.value : this.tagsJson,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CheckIn(')
          ..write('id: $id, ')
          ..write('dateKey: $dateKey, ')
          ..write('moodScore: $moodScore, ')
          ..write('energyScore: $energyScore, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, dateKey, moodScore, energyScore, tagsJson, notes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CheckIn &&
          other.id == this.id &&
          other.dateKey == this.dateKey &&
          other.moodScore == this.moodScore &&
          other.energyScore == this.energyScore &&
          other.tagsJson == this.tagsJson &&
          other.notes == this.notes);
}

class CheckInsCompanion extends UpdateCompanion<CheckIn> {
  final Value<int> id;
  final Value<String> dateKey;
  final Value<int?> moodScore;
  final Value<int?> energyScore;
  final Value<List<String>> tagsJson;
  final Value<String> notes;
  const CheckInsCompanion({
    this.id = const Value.absent(),
    this.dateKey = const Value.absent(),
    this.moodScore = const Value.absent(),
    this.energyScore = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.notes = const Value.absent(),
  });
  CheckInsCompanion.insert({
    this.id = const Value.absent(),
    required String dateKey,
    this.moodScore = const Value.absent(),
    this.energyScore = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.notes = const Value.absent(),
  }) : dateKey = Value(dateKey);
  static Insertable<CheckIn> custom({
    Expression<int>? id,
    Expression<String>? dateKey,
    Expression<int>? moodScore,
    Expression<int>? energyScore,
    Expression<String>? tagsJson,
    Expression<String>? notes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (dateKey != null) 'date_key': dateKey,
      if (moodScore != null) 'mood_score': moodScore,
      if (energyScore != null) 'energy_score': energyScore,
      if (tagsJson != null) 'tags_json': tagsJson,
      if (notes != null) 'notes': notes,
    });
  }

  CheckInsCompanion copyWith({
    Value<int>? id,
    Value<String>? dateKey,
    Value<int?>? moodScore,
    Value<int?>? energyScore,
    Value<List<String>>? tagsJson,
    Value<String>? notes,
  }) {
    return CheckInsCompanion(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      moodScore: moodScore ?? this.moodScore,
      energyScore: energyScore ?? this.energyScore,
      tagsJson: tagsJson ?? this.tagsJson,
      notes: notes ?? this.notes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (dateKey.present) {
      map['date_key'] = Variable<String>(dateKey.value);
    }
    if (moodScore.present) {
      map['mood_score'] = Variable<int>(moodScore.value);
    }
    if (energyScore.present) {
      map['energy_score'] = Variable<int>(energyScore.value);
    }
    if (tagsJson.present) {
      map['tags_json'] = Variable<String>(
        $CheckInsTable.$convertertagsJson.toSql(tagsJson.value),
      );
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CheckInsCompanion(')
          ..write('id: $id, ')
          ..write('dateKey: $dateKey, ')
          ..write('moodScore: $moodScore, ')
          ..write('energyScore: $energyScore, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }
}

class $RegimenSettingsTableTable extends RegimenSettingsTable
    with TableInfo<$RegimenSettingsTableTable, RegimenSettings> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RegimenSettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  late final GeneratedColumnWithTypeConverter<ConcentrationUnit, String>
  displayUnit =
      GeneratedColumn<String>(
        'display_unit',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('pg/mL'),
      ).withConverter<ConcentrationUnit>(
        $RegimenSettingsTableTable.$converterdisplayUnit,
      );
  @override
  late final GeneratedColumnWithTypeConverter<EstradiolEster, String>
  defaultEster =
      GeneratedColumn<String>(
        'default_ester',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('een'),
      ).withConverter<EstradiolEster>(
        $RegimenSettingsTableTable.$converterdefaultEster,
      );
  static const VerificationMeta _defaultDoseMgMeta = const VerificationMeta(
    'defaultDoseMg',
  );
  @override
  late final GeneratedColumn<double> defaultDoseMg = GeneratedColumn<double>(
    'default_dose_mg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(5.0),
  );
  static const VerificationMeta _intervalDaysMeta = const VerificationMeta(
    'intervalDays',
  );
  @override
  late final GeneratedColumn<double> intervalDays = GeneratedColumn<double>(
    'interval_days',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(7.0),
  );
  static const VerificationMeta _baselinePgMlMeta = const VerificationMeta(
    'baselinePgMl',
  );
  @override
  late final GeneratedColumn<double> baselinePgMl = GeneratedColumn<double>(
    'baseline_pg_ml',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  @override
  late final GeneratedColumnWithTypeConverter<AdministrationRoute, String>
  preferredRoute =
      GeneratedColumn<String>(
        'preferred_route',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('subq'),
      ).withConverter<AdministrationRoute>(
        $RegimenSettingsTableTable.$converterpreferredRoute,
      );
  static const VerificationMeta _stealthModeMeta = const VerificationMeta(
    'stealthMode',
  );
  @override
  late final GeneratedColumn<bool> stealthMode = GeneratedColumn<bool>(
    'stealth_mode',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("stealth_mode" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<AppThemePreference, String>
  themeMode =
      GeneratedColumn<String>(
        'theme_mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('system'),
      ).withConverter<AppThemePreference>(
        $RegimenSettingsTableTable.$converterthemeMode,
      );
  static const VerificationMeta _remindersEnabledMeta = const VerificationMeta(
    'remindersEnabled',
  );
  @override
  late final GeneratedColumn<bool> remindersEnabled = GeneratedColumn<bool>(
    'reminders_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("reminders_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _reminderMinutesFromMidnightMeta =
      const VerificationMeta('reminderMinutesFromMidnight');
  @override
  late final GeneratedColumn<int> reminderMinutesFromMidnight =
      GeneratedColumn<int>(
        'reminder_minutes_from_midnight',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        defaultValue: const Constant(540),
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayUnit,
    defaultEster,
    defaultDoseMg,
    intervalDays,
    baselinePgMl,
    preferredRoute,
    stealthMode,
    themeMode,
    remindersEnabled,
    reminderMinutesFromMidnight,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'regimen_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<RegimenSettings> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('default_dose_mg')) {
      context.handle(
        _defaultDoseMgMeta,
        defaultDoseMg.isAcceptableOrUnknown(
          data['default_dose_mg']!,
          _defaultDoseMgMeta,
        ),
      );
    }
    if (data.containsKey('interval_days')) {
      context.handle(
        _intervalDaysMeta,
        intervalDays.isAcceptableOrUnknown(
          data['interval_days']!,
          _intervalDaysMeta,
        ),
      );
    }
    if (data.containsKey('baseline_pg_ml')) {
      context.handle(
        _baselinePgMlMeta,
        baselinePgMl.isAcceptableOrUnknown(
          data['baseline_pg_ml']!,
          _baselinePgMlMeta,
        ),
      );
    }
    if (data.containsKey('stealth_mode')) {
      context.handle(
        _stealthModeMeta,
        stealthMode.isAcceptableOrUnknown(
          data['stealth_mode']!,
          _stealthModeMeta,
        ),
      );
    }
    if (data.containsKey('reminders_enabled')) {
      context.handle(
        _remindersEnabledMeta,
        remindersEnabled.isAcceptableOrUnknown(
          data['reminders_enabled']!,
          _remindersEnabledMeta,
        ),
      );
    }
    if (data.containsKey('reminder_minutes_from_midnight')) {
      context.handle(
        _reminderMinutesFromMidnightMeta,
        reminderMinutesFromMidnight.isAcceptableOrUnknown(
          data['reminder_minutes_from_midnight']!,
          _reminderMinutesFromMidnightMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RegimenSettings map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RegimenSettings(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      displayUnit: $RegimenSettingsTableTable.$converterdisplayUnit.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}display_unit'],
        )!,
      ),
      defaultEster: $RegimenSettingsTableTable.$converterdefaultEster.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}default_ester'],
        )!,
      ),
      defaultDoseMg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}default_dose_mg'],
      )!,
      intervalDays: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}interval_days'],
      )!,
      baselinePgMl: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}baseline_pg_ml'],
      )!,
      preferredRoute: $RegimenSettingsTableTable.$converterpreferredRoute
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.string,
              data['${effectivePrefix}preferred_route'],
            )!,
          ),
      stealthMode: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}stealth_mode'],
      )!,
      themeMode: $RegimenSettingsTableTable.$converterthemeMode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}theme_mode'],
        )!,
      ),
      remindersEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reminders_enabled'],
      )!,
      reminderMinutesFromMidnight: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reminder_minutes_from_midnight'],
      )!,
    );
  }

  @override
  $RegimenSettingsTableTable createAlias(String alias) {
    return $RegimenSettingsTableTable(attachedDatabase, alias);
  }

  static TypeConverter<ConcentrationUnit, String> $converterdisplayUnit =
      const ConcentrationUnitConverter();
  static TypeConverter<EstradiolEster, String> $converterdefaultEster =
      const EstradiolEsterConverter();
  static TypeConverter<AdministrationRoute, String> $converterpreferredRoute =
      const AdministrationRouteConverter();
  static TypeConverter<AppThemePreference, String> $converterthemeMode =
      const AppThemePreferenceConverter();
}

class RegimenSettings extends DataClass implements Insertable<RegimenSettings> {
  /// Singleton primary key constrained to `1`.
  final int id;

  /// Preferred serum estradiol display unit (`pg/mL` or `pmol/L`).
  final ConcentrationUnit displayUnit;

  /// Default estradiol ester pre-selected when logging or projecting shots.
  final EstradiolEster defaultEster;

  /// Default ester dose in milligrams (`mg`).
  final double defaultDoseMg;

  /// Target recurring dosing interval in days.
  final double intervalDays;

  /// Optional endogenous baseline serum estradiol in `pg/mL`.
  final double baselinePgMl;

  /// Preferred parenteral route (`im` or `subq`).
  final AdministrationRoute preferredRoute;

  /// Whether stealth / privacy-redacted labels are enabled in the UI.
  final bool stealthMode;

  /// Persisted UI theme preference (`system`, `light`, or `dark`).
  final AppThemePreference themeMode;

  /// Whether local scheduled shot reminders are enabled.
  final bool remindersEnabled;

  /// Preferred reminder time expressed as minutes from local midnight
  /// (`0..1439`; default `540` = 9:00 AM).
  final int reminderMinutesFromMidnight;
  const RegimenSettings({
    required this.id,
    required this.displayUnit,
    required this.defaultEster,
    required this.defaultDoseMg,
    required this.intervalDays,
    required this.baselinePgMl,
    required this.preferredRoute,
    required this.stealthMode,
    required this.themeMode,
    required this.remindersEnabled,
    required this.reminderMinutesFromMidnight,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['display_unit'] = Variable<String>(
        $RegimenSettingsTableTable.$converterdisplayUnit.toSql(displayUnit),
      );
    }
    {
      map['default_ester'] = Variable<String>(
        $RegimenSettingsTableTable.$converterdefaultEster.toSql(defaultEster),
      );
    }
    map['default_dose_mg'] = Variable<double>(defaultDoseMg);
    map['interval_days'] = Variable<double>(intervalDays);
    map['baseline_pg_ml'] = Variable<double>(baselinePgMl);
    {
      map['preferred_route'] = Variable<String>(
        $RegimenSettingsTableTable.$converterpreferredRoute.toSql(
          preferredRoute,
        ),
      );
    }
    map['stealth_mode'] = Variable<bool>(stealthMode);
    {
      map['theme_mode'] = Variable<String>(
        $RegimenSettingsTableTable.$converterthemeMode.toSql(themeMode),
      );
    }
    map['reminders_enabled'] = Variable<bool>(remindersEnabled);
    map['reminder_minutes_from_midnight'] = Variable<int>(
      reminderMinutesFromMidnight,
    );
    return map;
  }

  RegimenSettingsTableCompanion toCompanion(bool nullToAbsent) {
    return RegimenSettingsTableCompanion(
      id: Value(id),
      displayUnit: Value(displayUnit),
      defaultEster: Value(defaultEster),
      defaultDoseMg: Value(defaultDoseMg),
      intervalDays: Value(intervalDays),
      baselinePgMl: Value(baselinePgMl),
      preferredRoute: Value(preferredRoute),
      stealthMode: Value(stealthMode),
      themeMode: Value(themeMode),
      remindersEnabled: Value(remindersEnabled),
      reminderMinutesFromMidnight: Value(reminderMinutesFromMidnight),
    );
  }

  factory RegimenSettings.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RegimenSettings(
      id: serializer.fromJson<int>(json['id']),
      displayUnit: serializer.fromJson<ConcentrationUnit>(json['displayUnit']),
      defaultEster: serializer.fromJson<EstradiolEster>(json['defaultEster']),
      defaultDoseMg: serializer.fromJson<double>(json['defaultDoseMg']),
      intervalDays: serializer.fromJson<double>(json['intervalDays']),
      baselinePgMl: serializer.fromJson<double>(json['baselinePgMl']),
      preferredRoute: serializer.fromJson<AdministrationRoute>(
        json['preferredRoute'],
      ),
      stealthMode: serializer.fromJson<bool>(json['stealthMode']),
      themeMode: serializer.fromJson<AppThemePreference>(json['themeMode']),
      remindersEnabled: serializer.fromJson<bool>(json['remindersEnabled']),
      reminderMinutesFromMidnight: serializer.fromJson<int>(
        json['reminderMinutesFromMidnight'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'displayUnit': serializer.toJson<ConcentrationUnit>(displayUnit),
      'defaultEster': serializer.toJson<EstradiolEster>(defaultEster),
      'defaultDoseMg': serializer.toJson<double>(defaultDoseMg),
      'intervalDays': serializer.toJson<double>(intervalDays),
      'baselinePgMl': serializer.toJson<double>(baselinePgMl),
      'preferredRoute': serializer.toJson<AdministrationRoute>(preferredRoute),
      'stealthMode': serializer.toJson<bool>(stealthMode),
      'themeMode': serializer.toJson<AppThemePreference>(themeMode),
      'remindersEnabled': serializer.toJson<bool>(remindersEnabled),
      'reminderMinutesFromMidnight': serializer.toJson<int>(
        reminderMinutesFromMidnight,
      ),
    };
  }

  RegimenSettings copyWith({
    int? id,
    ConcentrationUnit? displayUnit,
    EstradiolEster? defaultEster,
    double? defaultDoseMg,
    double? intervalDays,
    double? baselinePgMl,
    AdministrationRoute? preferredRoute,
    bool? stealthMode,
    AppThemePreference? themeMode,
    bool? remindersEnabled,
    int? reminderMinutesFromMidnight,
  }) => RegimenSettings(
    id: id ?? this.id,
    displayUnit: displayUnit ?? this.displayUnit,
    defaultEster: defaultEster ?? this.defaultEster,
    defaultDoseMg: defaultDoseMg ?? this.defaultDoseMg,
    intervalDays: intervalDays ?? this.intervalDays,
    baselinePgMl: baselinePgMl ?? this.baselinePgMl,
    preferredRoute: preferredRoute ?? this.preferredRoute,
    stealthMode: stealthMode ?? this.stealthMode,
    themeMode: themeMode ?? this.themeMode,
    remindersEnabled: remindersEnabled ?? this.remindersEnabled,
    reminderMinutesFromMidnight:
        reminderMinutesFromMidnight ?? this.reminderMinutesFromMidnight,
  );
  RegimenSettings copyWithCompanion(RegimenSettingsTableCompanion data) {
    return RegimenSettings(
      id: data.id.present ? data.id.value : this.id,
      displayUnit: data.displayUnit.present
          ? data.displayUnit.value
          : this.displayUnit,
      defaultEster: data.defaultEster.present
          ? data.defaultEster.value
          : this.defaultEster,
      defaultDoseMg: data.defaultDoseMg.present
          ? data.defaultDoseMg.value
          : this.defaultDoseMg,
      intervalDays: data.intervalDays.present
          ? data.intervalDays.value
          : this.intervalDays,
      baselinePgMl: data.baselinePgMl.present
          ? data.baselinePgMl.value
          : this.baselinePgMl,
      preferredRoute: data.preferredRoute.present
          ? data.preferredRoute.value
          : this.preferredRoute,
      stealthMode: data.stealthMode.present
          ? data.stealthMode.value
          : this.stealthMode,
      themeMode: data.themeMode.present ? data.themeMode.value : this.themeMode,
      remindersEnabled: data.remindersEnabled.present
          ? data.remindersEnabled.value
          : this.remindersEnabled,
      reminderMinutesFromMidnight: data.reminderMinutesFromMidnight.present
          ? data.reminderMinutesFromMidnight.value
          : this.reminderMinutesFromMidnight,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RegimenSettings(')
          ..write('id: $id, ')
          ..write('displayUnit: $displayUnit, ')
          ..write('defaultEster: $defaultEster, ')
          ..write('defaultDoseMg: $defaultDoseMg, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('baselinePgMl: $baselinePgMl, ')
          ..write('preferredRoute: $preferredRoute, ')
          ..write('stealthMode: $stealthMode, ')
          ..write('themeMode: $themeMode, ')
          ..write('remindersEnabled: $remindersEnabled, ')
          ..write('reminderMinutesFromMidnight: $reminderMinutesFromMidnight')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    displayUnit,
    defaultEster,
    defaultDoseMg,
    intervalDays,
    baselinePgMl,
    preferredRoute,
    stealthMode,
    themeMode,
    remindersEnabled,
    reminderMinutesFromMidnight,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RegimenSettings &&
          other.id == this.id &&
          other.displayUnit == this.displayUnit &&
          other.defaultEster == this.defaultEster &&
          other.defaultDoseMg == this.defaultDoseMg &&
          other.intervalDays == this.intervalDays &&
          other.baselinePgMl == this.baselinePgMl &&
          other.preferredRoute == this.preferredRoute &&
          other.stealthMode == this.stealthMode &&
          other.themeMode == this.themeMode &&
          other.remindersEnabled == this.remindersEnabled &&
          other.reminderMinutesFromMidnight ==
              this.reminderMinutesFromMidnight);
}

class RegimenSettingsTableCompanion extends UpdateCompanion<RegimenSettings> {
  final Value<int> id;
  final Value<ConcentrationUnit> displayUnit;
  final Value<EstradiolEster> defaultEster;
  final Value<double> defaultDoseMg;
  final Value<double> intervalDays;
  final Value<double> baselinePgMl;
  final Value<AdministrationRoute> preferredRoute;
  final Value<bool> stealthMode;
  final Value<AppThemePreference> themeMode;
  final Value<bool> remindersEnabled;
  final Value<int> reminderMinutesFromMidnight;
  const RegimenSettingsTableCompanion({
    this.id = const Value.absent(),
    this.displayUnit = const Value.absent(),
    this.defaultEster = const Value.absent(),
    this.defaultDoseMg = const Value.absent(),
    this.intervalDays = const Value.absent(),
    this.baselinePgMl = const Value.absent(),
    this.preferredRoute = const Value.absent(),
    this.stealthMode = const Value.absent(),
    this.themeMode = const Value.absent(),
    this.remindersEnabled = const Value.absent(),
    this.reminderMinutesFromMidnight = const Value.absent(),
  });
  RegimenSettingsTableCompanion.insert({
    this.id = const Value.absent(),
    this.displayUnit = const Value.absent(),
    this.defaultEster = const Value.absent(),
    this.defaultDoseMg = const Value.absent(),
    this.intervalDays = const Value.absent(),
    this.baselinePgMl = const Value.absent(),
    this.preferredRoute = const Value.absent(),
    this.stealthMode = const Value.absent(),
    this.themeMode = const Value.absent(),
    this.remindersEnabled = const Value.absent(),
    this.reminderMinutesFromMidnight = const Value.absent(),
  });
  static Insertable<RegimenSettings> custom({
    Expression<int>? id,
    Expression<String>? displayUnit,
    Expression<String>? defaultEster,
    Expression<double>? defaultDoseMg,
    Expression<double>? intervalDays,
    Expression<double>? baselinePgMl,
    Expression<String>? preferredRoute,
    Expression<bool>? stealthMode,
    Expression<String>? themeMode,
    Expression<bool>? remindersEnabled,
    Expression<int>? reminderMinutesFromMidnight,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayUnit != null) 'display_unit': displayUnit,
      if (defaultEster != null) 'default_ester': defaultEster,
      if (defaultDoseMg != null) 'default_dose_mg': defaultDoseMg,
      if (intervalDays != null) 'interval_days': intervalDays,
      if (baselinePgMl != null) 'baseline_pg_ml': baselinePgMl,
      if (preferredRoute != null) 'preferred_route': preferredRoute,
      if (stealthMode != null) 'stealth_mode': stealthMode,
      if (themeMode != null) 'theme_mode': themeMode,
      if (remindersEnabled != null) 'reminders_enabled': remindersEnabled,
      if (reminderMinutesFromMidnight != null)
        'reminder_minutes_from_midnight': reminderMinutesFromMidnight,
    });
  }

  RegimenSettingsTableCompanion copyWith({
    Value<int>? id,
    Value<ConcentrationUnit>? displayUnit,
    Value<EstradiolEster>? defaultEster,
    Value<double>? defaultDoseMg,
    Value<double>? intervalDays,
    Value<double>? baselinePgMl,
    Value<AdministrationRoute>? preferredRoute,
    Value<bool>? stealthMode,
    Value<AppThemePreference>? themeMode,
    Value<bool>? remindersEnabled,
    Value<int>? reminderMinutesFromMidnight,
  }) {
    return RegimenSettingsTableCompanion(
      id: id ?? this.id,
      displayUnit: displayUnit ?? this.displayUnit,
      defaultEster: defaultEster ?? this.defaultEster,
      defaultDoseMg: defaultDoseMg ?? this.defaultDoseMg,
      intervalDays: intervalDays ?? this.intervalDays,
      baselinePgMl: baselinePgMl ?? this.baselinePgMl,
      preferredRoute: preferredRoute ?? this.preferredRoute,
      stealthMode: stealthMode ?? this.stealthMode,
      themeMode: themeMode ?? this.themeMode,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      reminderMinutesFromMidnight:
          reminderMinutesFromMidnight ?? this.reminderMinutesFromMidnight,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (displayUnit.present) {
      map['display_unit'] = Variable<String>(
        $RegimenSettingsTableTable.$converterdisplayUnit.toSql(
          displayUnit.value,
        ),
      );
    }
    if (defaultEster.present) {
      map['default_ester'] = Variable<String>(
        $RegimenSettingsTableTable.$converterdefaultEster.toSql(
          defaultEster.value,
        ),
      );
    }
    if (defaultDoseMg.present) {
      map['default_dose_mg'] = Variable<double>(defaultDoseMg.value);
    }
    if (intervalDays.present) {
      map['interval_days'] = Variable<double>(intervalDays.value);
    }
    if (baselinePgMl.present) {
      map['baseline_pg_ml'] = Variable<double>(baselinePgMl.value);
    }
    if (preferredRoute.present) {
      map['preferred_route'] = Variable<String>(
        $RegimenSettingsTableTable.$converterpreferredRoute.toSql(
          preferredRoute.value,
        ),
      );
    }
    if (stealthMode.present) {
      map['stealth_mode'] = Variable<bool>(stealthMode.value);
    }
    if (themeMode.present) {
      map['theme_mode'] = Variable<String>(
        $RegimenSettingsTableTable.$converterthemeMode.toSql(themeMode.value),
      );
    }
    if (remindersEnabled.present) {
      map['reminders_enabled'] = Variable<bool>(remindersEnabled.value);
    }
    if (reminderMinutesFromMidnight.present) {
      map['reminder_minutes_from_midnight'] = Variable<int>(
        reminderMinutesFromMidnight.value,
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RegimenSettingsTableCompanion(')
          ..write('id: $id, ')
          ..write('displayUnit: $displayUnit, ')
          ..write('defaultEster: $defaultEster, ')
          ..write('defaultDoseMg: $defaultDoseMg, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('baselinePgMl: $baselinePgMl, ')
          ..write('preferredRoute: $preferredRoute, ')
          ..write('stealthMode: $stealthMode, ')
          ..write('themeMode: $themeMode, ')
          ..write('remindersEnabled: $remindersEnabled, ')
          ..write('reminderMinutesFromMidnight: $reminderMinutesFromMidnight')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $VialsTable vials = $VialsTable(this);
  late final $InjectionsTable injections = $InjectionsTable(this);
  late final $LabResultsTable labResults = $LabResultsTable(this);
  late final $CheckInsTable checkIns = $CheckInsTable(this);
  late final $RegimenSettingsTableTable regimenSettingsTable =
      $RegimenSettingsTableTable(this);
  late final Index idxInjectionsTimestamp = Index(
    'idx_injections_timestamp',
    'CREATE INDEX idx_injections_timestamp ON injections (timestamp_utc_ms)',
  );
  late final Index idxInjectionsVialId = Index(
    'idx_injections_vial_id',
    'CREATE INDEX idx_injections_vial_id ON injections (vial_id)',
  );
  late final Index idxLabResultsDrawnAt = Index(
    'idx_lab_results_drawn_at',
    'CREATE INDEX idx_lab_results_drawn_at ON lab_results (drawn_at_utc_ms)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    vials,
    injections,
    labResults,
    checkIns,
    regimenSettingsTable,
    idxInjectionsTimestamp,
    idxInjectionsVialId,
    idxLabResultsDrawnAt,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'vials',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('injections', kind: UpdateKind.update)],
    ),
  ]);
}

typedef $$VialsTableCreateCompanionBuilder =
    VialsCompanion Function({
      Value<int> id,
      required String label,
      required EstradiolEster ester,
      required double concentrationMgPerMl,
      Value<double?> totalVolumeMl,
      Value<int?> openedAtUtcMs,
      Value<bool> isActive,
    });
typedef $$VialsTableUpdateCompanionBuilder =
    VialsCompanion Function({
      Value<int> id,
      Value<String> label,
      Value<EstradiolEster> ester,
      Value<double> concentrationMgPerMl,
      Value<double?> totalVolumeMl,
      Value<int?> openedAtUtcMs,
      Value<bool> isActive,
    });

final class $$VialsTableReferences
    extends BaseReferences<_$AppDatabase, $VialsTable, Vial> {
  $$VialsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$InjectionsTable, List<Injection>>
  _injectionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.injections,
    aliasName: 'vials__id__injections__vial_id',
  );

  $$InjectionsTableProcessedTableManager get injectionsRefs {
    final manager = $$InjectionsTableTableManager(
      $_db,
      $_db.injections,
    ).filter((f) => f.vialId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_injectionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$VialsTableFilterComposer extends Composer<_$AppDatabase, $VialsTable> {
  $$VialsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EstradiolEster, EstradiolEster, String>
  get ester => $composableBuilder(
    column: $table.ester,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<double> get concentrationMgPerMl => $composableBuilder(
    column: $table.concentrationMgPerMl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get totalVolumeMl => $composableBuilder(
    column: $table.totalVolumeMl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get openedAtUtcMs => $composableBuilder(
    column: $table.openedAtUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> injectionsRefs(
    Expression<bool> Function($$InjectionsTableFilterComposer f) f,
  ) {
    final $$InjectionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.injections,
      getReferencedColumn: (t) => t.vialId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InjectionsTableFilterComposer(
            $db: $db,
            $table: $db.injections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$VialsTableOrderingComposer
    extends Composer<_$AppDatabase, $VialsTable> {
  $$VialsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ester => $composableBuilder(
    column: $table.ester,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get concentrationMgPerMl => $composableBuilder(
    column: $table.concentrationMgPerMl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get totalVolumeMl => $composableBuilder(
    column: $table.totalVolumeMl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get openedAtUtcMs => $composableBuilder(
    column: $table.openedAtUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VialsTableAnnotationComposer
    extends Composer<_$AppDatabase, $VialsTable> {
  $$VialsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumnWithTypeConverter<EstradiolEster, String> get ester =>
      $composableBuilder(column: $table.ester, builder: (column) => column);

  GeneratedColumn<double> get concentrationMgPerMl => $composableBuilder(
    column: $table.concentrationMgPerMl,
    builder: (column) => column,
  );

  GeneratedColumn<double> get totalVolumeMl => $composableBuilder(
    column: $table.totalVolumeMl,
    builder: (column) => column,
  );

  GeneratedColumn<int> get openedAtUtcMs => $composableBuilder(
    column: $table.openedAtUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  Expression<T> injectionsRefs<T extends Object>(
    Expression<T> Function($$InjectionsTableAnnotationComposer a) f,
  ) {
    final $$InjectionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.injections,
      getReferencedColumn: (t) => t.vialId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InjectionsTableAnnotationComposer(
            $db: $db,
            $table: $db.injections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$VialsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VialsTable,
          Vial,
          $$VialsTableFilterComposer,
          $$VialsTableOrderingComposer,
          $$VialsTableAnnotationComposer,
          $$VialsTableCreateCompanionBuilder,
          $$VialsTableUpdateCompanionBuilder,
          (Vial, $$VialsTableReferences),
          Vial,
          PrefetchHooks Function({bool injectionsRefs})
        > {
  $$VialsTableTableManager(_$AppDatabase db, $VialsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VialsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VialsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VialsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<EstradiolEster> ester = const Value.absent(),
                Value<double> concentrationMgPerMl = const Value.absent(),
                Value<double?> totalVolumeMl = const Value.absent(),
                Value<int?> openedAtUtcMs = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
              }) => VialsCompanion(
                id: id,
                label: label,
                ester: ester,
                concentrationMgPerMl: concentrationMgPerMl,
                totalVolumeMl: totalVolumeMl,
                openedAtUtcMs: openedAtUtcMs,
                isActive: isActive,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String label,
                required EstradiolEster ester,
                required double concentrationMgPerMl,
                Value<double?> totalVolumeMl = const Value.absent(),
                Value<int?> openedAtUtcMs = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
              }) => VialsCompanion.insert(
                id: id,
                label: label,
                ester: ester,
                concentrationMgPerMl: concentrationMgPerMl,
                totalVolumeMl: totalVolumeMl,
                openedAtUtcMs: openedAtUtcMs,
                isActive: isActive,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VialsTable, Vial>(table),
                  $$VialsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({injectionsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (injectionsRefs) db.injections],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (injectionsRefs)
                    await $_getPrefetchedDataByColumns<
                      Vial,
                      $VialsTable,
                      Injection,
                      $InjectionsTable
                    >(
                      currentTable: table,
                      referencedTable: $$VialsTableReferences
                          ._injectionsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$VialsTableReferences(db, table, p0).injectionsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'vial_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$VialsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VialsTable,
      Vial,
      $$VialsTableFilterComposer,
      $$VialsTableOrderingComposer,
      $$VialsTableAnnotationComposer,
      $$VialsTableCreateCompanionBuilder,
      $$VialsTableUpdateCompanionBuilder,
      (Vial, $$VialsTableReferences),
      Vial,
      PrefetchHooks Function({bool injectionsRefs})
    >;
typedef $$InjectionsTableCreateCompanionBuilder =
    InjectionsCompanion Function({
      Value<int> id,
      required int timestampUtcMs,
      required EstradiolEster ester,
      required double doseMg,
      Value<double?> drawnMl,
      Value<int?> vialId,
      required AdministrationRoute route,
      Value<InjectionSite?> injectionSite,
      Value<String> notes,
      required int createdAtUtcMs,
    });
typedef $$InjectionsTableUpdateCompanionBuilder =
    InjectionsCompanion Function({
      Value<int> id,
      Value<int> timestampUtcMs,
      Value<EstradiolEster> ester,
      Value<double> doseMg,
      Value<double?> drawnMl,
      Value<int?> vialId,
      Value<AdministrationRoute> route,
      Value<InjectionSite?> injectionSite,
      Value<String> notes,
      Value<int> createdAtUtcMs,
    });

final class $$InjectionsTableReferences
    extends BaseReferences<_$AppDatabase, $InjectionsTable, Injection> {
  $$InjectionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $VialsTable _vialIdTable(_$AppDatabase db) =>
      db.vials.createAlias('injections__vial_id__vials__id');

  $$VialsTableProcessedTableManager? get vialId {
    final $_column = $_itemColumn<int>('vial_id');
    if ($_column == null) return null;
    final manager = $$VialsTableTableManager(
      $_db,
      $_db.vials,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_vialIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$InjectionsTableFilterComposer
    extends Composer<_$AppDatabase, $InjectionsTable> {
  $$InjectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timestampUtcMs => $composableBuilder(
    column: $table.timestampUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EstradiolEster, EstradiolEster, String>
  get ester => $composableBuilder(
    column: $table.ester,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<double> get doseMg => $composableBuilder(
    column: $table.doseMg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get drawnMl => $composableBuilder(
    column: $table.drawnMl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    AdministrationRoute,
    AdministrationRoute,
    String
  >
  get route => $composableBuilder(
    column: $table.route,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<InjectionSite?, InjectionSite, String>
  get injectionSite => $composableBuilder(
    column: $table.injectionSite,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtUtcMs => $composableBuilder(
    column: $table.createdAtUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  $$VialsTableFilterComposer get vialId {
    final $$VialsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.vialId,
      referencedTable: $db.vials,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VialsTableFilterComposer(
            $db: $db,
            $table: $db.vials,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InjectionsTableOrderingComposer
    extends Composer<_$AppDatabase, $InjectionsTable> {
  $$InjectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timestampUtcMs => $composableBuilder(
    column: $table.timestampUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ester => $composableBuilder(
    column: $table.ester,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get doseMg => $composableBuilder(
    column: $table.doseMg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get drawnMl => $composableBuilder(
    column: $table.drawnMl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get route => $composableBuilder(
    column: $table.route,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get injectionSite => $composableBuilder(
    column: $table.injectionSite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtUtcMs => $composableBuilder(
    column: $table.createdAtUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$VialsTableOrderingComposer get vialId {
    final $$VialsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.vialId,
      referencedTable: $db.vials,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VialsTableOrderingComposer(
            $db: $db,
            $table: $db.vials,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InjectionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $InjectionsTable> {
  $$InjectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get timestampUtcMs => $composableBuilder(
    column: $table.timestampUtcMs,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<EstradiolEster, String> get ester =>
      $composableBuilder(column: $table.ester, builder: (column) => column);

  GeneratedColumn<double> get doseMg =>
      $composableBuilder(column: $table.doseMg, builder: (column) => column);

  GeneratedColumn<double> get drawnMl =>
      $composableBuilder(column: $table.drawnMl, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AdministrationRoute, String> get route =>
      $composableBuilder(column: $table.route, builder: (column) => column);

  GeneratedColumnWithTypeConverter<InjectionSite?, String> get injectionSite =>
      $composableBuilder(
        column: $table.injectionSite,
        builder: (column) => column,
      );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<int> get createdAtUtcMs => $composableBuilder(
    column: $table.createdAtUtcMs,
    builder: (column) => column,
  );

  $$VialsTableAnnotationComposer get vialId {
    final $$VialsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.vialId,
      referencedTable: $db.vials,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VialsTableAnnotationComposer(
            $db: $db,
            $table: $db.vials,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InjectionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InjectionsTable,
          Injection,
          $$InjectionsTableFilterComposer,
          $$InjectionsTableOrderingComposer,
          $$InjectionsTableAnnotationComposer,
          $$InjectionsTableCreateCompanionBuilder,
          $$InjectionsTableUpdateCompanionBuilder,
          (Injection, $$InjectionsTableReferences),
          Injection,
          PrefetchHooks Function({bool vialId})
        > {
  $$InjectionsTableTableManager(_$AppDatabase db, $InjectionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InjectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InjectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InjectionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> timestampUtcMs = const Value.absent(),
                Value<EstradiolEster> ester = const Value.absent(),
                Value<double> doseMg = const Value.absent(),
                Value<double?> drawnMl = const Value.absent(),
                Value<int?> vialId = const Value.absent(),
                Value<AdministrationRoute> route = const Value.absent(),
                Value<InjectionSite?> injectionSite = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<int> createdAtUtcMs = const Value.absent(),
              }) => InjectionsCompanion(
                id: id,
                timestampUtcMs: timestampUtcMs,
                ester: ester,
                doseMg: doseMg,
                drawnMl: drawnMl,
                vialId: vialId,
                route: route,
                injectionSite: injectionSite,
                notes: notes,
                createdAtUtcMs: createdAtUtcMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int timestampUtcMs,
                required EstradiolEster ester,
                required double doseMg,
                Value<double?> drawnMl = const Value.absent(),
                Value<int?> vialId = const Value.absent(),
                required AdministrationRoute route,
                Value<InjectionSite?> injectionSite = const Value.absent(),
                Value<String> notes = const Value.absent(),
                required int createdAtUtcMs,
              }) => InjectionsCompanion.insert(
                id: id,
                timestampUtcMs: timestampUtcMs,
                ester: ester,
                doseMg: doseMg,
                drawnMl: drawnMl,
                vialId: vialId,
                route: route,
                injectionSite: injectionSite,
                notes: notes,
                createdAtUtcMs: createdAtUtcMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$InjectionsTable, Injection>(table),
                  $$InjectionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({vialId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (vialId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.vialId,
                                referencedTable: $$InjectionsTableReferences
                                    ._vialIdTable(db),
                                referencedColumn: $$InjectionsTableReferences
                                    ._vialIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$InjectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InjectionsTable,
      Injection,
      $$InjectionsTableFilterComposer,
      $$InjectionsTableOrderingComposer,
      $$InjectionsTableAnnotationComposer,
      $$InjectionsTableCreateCompanionBuilder,
      $$InjectionsTableUpdateCompanionBuilder,
      (Injection, $$InjectionsTableReferences),
      Injection,
      PrefetchHooks Function({bool vialId})
    >;
typedef $$LabResultsTableCreateCompanionBuilder =
    LabResultsCompanion Function({
      Value<int> id,
      required int drawnAtUtcMs,
      required double estradiolPgMl,
      Value<double?> testosteroneNgDl,
      Value<bool> isTroughDraw,
      Value<String> notes,
    });
typedef $$LabResultsTableUpdateCompanionBuilder =
    LabResultsCompanion Function({
      Value<int> id,
      Value<int> drawnAtUtcMs,
      Value<double> estradiolPgMl,
      Value<double?> testosteroneNgDl,
      Value<bool> isTroughDraw,
      Value<String> notes,
    });

class $$LabResultsTableFilterComposer
    extends Composer<_$AppDatabase, $LabResultsTable> {
  $$LabResultsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get drawnAtUtcMs => $composableBuilder(
    column: $table.drawnAtUtcMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get estradiolPgMl => $composableBuilder(
    column: $table.estradiolPgMl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get testosteroneNgDl => $composableBuilder(
    column: $table.testosteroneNgDl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isTroughDraw => $composableBuilder(
    column: $table.isTroughDraw,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LabResultsTableOrderingComposer
    extends Composer<_$AppDatabase, $LabResultsTable> {
  $$LabResultsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get drawnAtUtcMs => $composableBuilder(
    column: $table.drawnAtUtcMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get estradiolPgMl => $composableBuilder(
    column: $table.estradiolPgMl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get testosteroneNgDl => $composableBuilder(
    column: $table.testosteroneNgDl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isTroughDraw => $composableBuilder(
    column: $table.isTroughDraw,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LabResultsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LabResultsTable> {
  $$LabResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get drawnAtUtcMs => $composableBuilder(
    column: $table.drawnAtUtcMs,
    builder: (column) => column,
  );

  GeneratedColumn<double> get estradiolPgMl => $composableBuilder(
    column: $table.estradiolPgMl,
    builder: (column) => column,
  );

  GeneratedColumn<double> get testosteroneNgDl => $composableBuilder(
    column: $table.testosteroneNgDl,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isTroughDraw => $composableBuilder(
    column: $table.isTroughDraw,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);
}

class $$LabResultsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LabResultsTable,
          LabResult,
          $$LabResultsTableFilterComposer,
          $$LabResultsTableOrderingComposer,
          $$LabResultsTableAnnotationComposer,
          $$LabResultsTableCreateCompanionBuilder,
          $$LabResultsTableUpdateCompanionBuilder,
          (
            LabResult,
            BaseReferences<_$AppDatabase, $LabResultsTable, LabResult>,
          ),
          LabResult,
          PrefetchHooks Function()
        > {
  $$LabResultsTableTableManager(_$AppDatabase db, $LabResultsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LabResultsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LabResultsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LabResultsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> drawnAtUtcMs = const Value.absent(),
                Value<double> estradiolPgMl = const Value.absent(),
                Value<double?> testosteroneNgDl = const Value.absent(),
                Value<bool> isTroughDraw = const Value.absent(),
                Value<String> notes = const Value.absent(),
              }) => LabResultsCompanion(
                id: id,
                drawnAtUtcMs: drawnAtUtcMs,
                estradiolPgMl: estradiolPgMl,
                testosteroneNgDl: testosteroneNgDl,
                isTroughDraw: isTroughDraw,
                notes: notes,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int drawnAtUtcMs,
                required double estradiolPgMl,
                Value<double?> testosteroneNgDl = const Value.absent(),
                Value<bool> isTroughDraw = const Value.absent(),
                Value<String> notes = const Value.absent(),
              }) => LabResultsCompanion.insert(
                id: id,
                drawnAtUtcMs: drawnAtUtcMs,
                estradiolPgMl: estradiolPgMl,
                testosteroneNgDl: testosteroneNgDl,
                isTroughDraw: isTroughDraw,
                notes: notes,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LabResultsTable, LabResult>(table),
                  BaseReferences<_$AppDatabase, $LabResultsTable, LabResult>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LabResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LabResultsTable,
      LabResult,
      $$LabResultsTableFilterComposer,
      $$LabResultsTableOrderingComposer,
      $$LabResultsTableAnnotationComposer,
      $$LabResultsTableCreateCompanionBuilder,
      $$LabResultsTableUpdateCompanionBuilder,
      (LabResult, BaseReferences<_$AppDatabase, $LabResultsTable, LabResult>),
      LabResult,
      PrefetchHooks Function()
    >;
typedef $$CheckInsTableCreateCompanionBuilder =
    CheckInsCompanion Function({
      Value<int> id,
      required String dateKey,
      Value<int?> moodScore,
      Value<int?> energyScore,
      Value<List<String>> tagsJson,
      Value<String> notes,
    });
typedef $$CheckInsTableUpdateCompanionBuilder =
    CheckInsCompanion Function({
      Value<int> id,
      Value<String> dateKey,
      Value<int?> moodScore,
      Value<int?> energyScore,
      Value<List<String>> tagsJson,
      Value<String> notes,
    });

class $$CheckInsTableFilterComposer
    extends Composer<_$AppDatabase, $CheckInsTable> {
  $$CheckInsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dateKey => $composableBuilder(
    column: $table.dateKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get moodScore => $composableBuilder(
    column: $table.moodScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get energyScore => $composableBuilder(
    column: $table.energyScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
  get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CheckInsTableOrderingComposer
    extends Composer<_$AppDatabase, $CheckInsTable> {
  $$CheckInsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dateKey => $composableBuilder(
    column: $table.dateKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get moodScore => $composableBuilder(
    column: $table.moodScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get energyScore => $composableBuilder(
    column: $table.energyScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CheckInsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CheckInsTable> {
  $$CheckInsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => column);

  GeneratedColumn<int> get moodScore =>
      $composableBuilder(column: $table.moodScore, builder: (column) => column);

  GeneratedColumn<int> get energyScore => $composableBuilder(
    column: $table.energyScore,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<List<String>, String> get tagsJson =>
      $composableBuilder(column: $table.tagsJson, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);
}

class $$CheckInsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CheckInsTable,
          CheckIn,
          $$CheckInsTableFilterComposer,
          $$CheckInsTableOrderingComposer,
          $$CheckInsTableAnnotationComposer,
          $$CheckInsTableCreateCompanionBuilder,
          $$CheckInsTableUpdateCompanionBuilder,
          (CheckIn, BaseReferences<_$AppDatabase, $CheckInsTable, CheckIn>),
          CheckIn,
          PrefetchHooks Function()
        > {
  $$CheckInsTableTableManager(_$AppDatabase db, $CheckInsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CheckInsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CheckInsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CheckInsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> dateKey = const Value.absent(),
                Value<int?> moodScore = const Value.absent(),
                Value<int?> energyScore = const Value.absent(),
                Value<List<String>> tagsJson = const Value.absent(),
                Value<String> notes = const Value.absent(),
              }) => CheckInsCompanion(
                id: id,
                dateKey: dateKey,
                moodScore: moodScore,
                energyScore: energyScore,
                tagsJson: tagsJson,
                notes: notes,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String dateKey,
                Value<int?> moodScore = const Value.absent(),
                Value<int?> energyScore = const Value.absent(),
                Value<List<String>> tagsJson = const Value.absent(),
                Value<String> notes = const Value.absent(),
              }) => CheckInsCompanion.insert(
                id: id,
                dateKey: dateKey,
                moodScore: moodScore,
                energyScore: energyScore,
                tagsJson: tagsJson,
                notes: notes,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CheckInsTable, CheckIn>(table),
                  BaseReferences<_$AppDatabase, $CheckInsTable, CheckIn>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CheckInsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CheckInsTable,
      CheckIn,
      $$CheckInsTableFilterComposer,
      $$CheckInsTableOrderingComposer,
      $$CheckInsTableAnnotationComposer,
      $$CheckInsTableCreateCompanionBuilder,
      $$CheckInsTableUpdateCompanionBuilder,
      (CheckIn, BaseReferences<_$AppDatabase, $CheckInsTable, CheckIn>),
      CheckIn,
      PrefetchHooks Function()
    >;
typedef $$RegimenSettingsTableTableCreateCompanionBuilder =
    RegimenSettingsTableCompanion Function({
      Value<int> id,
      Value<ConcentrationUnit> displayUnit,
      Value<EstradiolEster> defaultEster,
      Value<double> defaultDoseMg,
      Value<double> intervalDays,
      Value<double> baselinePgMl,
      Value<AdministrationRoute> preferredRoute,
      Value<bool> stealthMode,
      Value<AppThemePreference> themeMode,
      Value<bool> remindersEnabled,
      Value<int> reminderMinutesFromMidnight,
    });
typedef $$RegimenSettingsTableTableUpdateCompanionBuilder =
    RegimenSettingsTableCompanion Function({
      Value<int> id,
      Value<ConcentrationUnit> displayUnit,
      Value<EstradiolEster> defaultEster,
      Value<double> defaultDoseMg,
      Value<double> intervalDays,
      Value<double> baselinePgMl,
      Value<AdministrationRoute> preferredRoute,
      Value<bool> stealthMode,
      Value<AppThemePreference> themeMode,
      Value<bool> remindersEnabled,
      Value<int> reminderMinutesFromMidnight,
    });

class $$RegimenSettingsTableTableFilterComposer
    extends Composer<_$AppDatabase, $RegimenSettingsTableTable> {
  $$RegimenSettingsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ConcentrationUnit, ConcentrationUnit, String>
  get displayUnit => $composableBuilder(
    column: $table.displayUnit,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<EstradiolEster, EstradiolEster, String>
  get defaultEster => $composableBuilder(
    column: $table.defaultEster,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<double> get defaultDoseMg => $composableBuilder(
    column: $table.defaultDoseMg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get baselinePgMl => $composableBuilder(
    column: $table.baselinePgMl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    AdministrationRoute,
    AdministrationRoute,
    String
  >
  get preferredRoute => $composableBuilder(
    column: $table.preferredRoute,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get stealthMode => $composableBuilder(
    column: $table.stealthMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AppThemePreference, AppThemePreference, String>
  get themeMode => $composableBuilder(
    column: $table.themeMode,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get remindersEnabled => $composableBuilder(
    column: $table.remindersEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reminderMinutesFromMidnight => $composableBuilder(
    column: $table.reminderMinutesFromMidnight,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RegimenSettingsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $RegimenSettingsTableTable> {
  $$RegimenSettingsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayUnit => $composableBuilder(
    column: $table.displayUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultEster => $composableBuilder(
    column: $table.defaultEster,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get defaultDoseMg => $composableBuilder(
    column: $table.defaultDoseMg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get baselinePgMl => $composableBuilder(
    column: $table.baselinePgMl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get preferredRoute => $composableBuilder(
    column: $table.preferredRoute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get stealthMode => $composableBuilder(
    column: $table.stealthMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get themeMode => $composableBuilder(
    column: $table.themeMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get remindersEnabled => $composableBuilder(
    column: $table.remindersEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reminderMinutesFromMidnight => $composableBuilder(
    column: $table.reminderMinutesFromMidnight,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RegimenSettingsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $RegimenSettingsTableTable> {
  $$RegimenSettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ConcentrationUnit, String> get displayUnit =>
      $composableBuilder(
        column: $table.displayUnit,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<EstradiolEster, String> get defaultEster =>
      $composableBuilder(
        column: $table.defaultEster,
        builder: (column) => column,
      );

  GeneratedColumn<double> get defaultDoseMg => $composableBuilder(
    column: $table.defaultDoseMg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => column,
  );

  GeneratedColumn<double> get baselinePgMl => $composableBuilder(
    column: $table.baselinePgMl,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<AdministrationRoute, String>
  get preferredRoute => $composableBuilder(
    column: $table.preferredRoute,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get stealthMode => $composableBuilder(
    column: $table.stealthMode,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<AppThemePreference, String> get themeMode =>
      $composableBuilder(column: $table.themeMode, builder: (column) => column);

  GeneratedColumn<bool> get remindersEnabled => $composableBuilder(
    column: $table.remindersEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reminderMinutesFromMidnight => $composableBuilder(
    column: $table.reminderMinutesFromMidnight,
    builder: (column) => column,
  );
}

class $$RegimenSettingsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RegimenSettingsTableTable,
          RegimenSettings,
          $$RegimenSettingsTableTableFilterComposer,
          $$RegimenSettingsTableTableOrderingComposer,
          $$RegimenSettingsTableTableAnnotationComposer,
          $$RegimenSettingsTableTableCreateCompanionBuilder,
          $$RegimenSettingsTableTableUpdateCompanionBuilder,
          (
            RegimenSettings,
            BaseReferences<
              _$AppDatabase,
              $RegimenSettingsTableTable,
              RegimenSettings
            >,
          ),
          RegimenSettings,
          PrefetchHooks Function()
        > {
  $$RegimenSettingsTableTableTableManager(
    _$AppDatabase db,
    $RegimenSettingsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RegimenSettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RegimenSettingsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$RegimenSettingsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<ConcentrationUnit> displayUnit = const Value.absent(),
                Value<EstradiolEster> defaultEster = const Value.absent(),
                Value<double> defaultDoseMg = const Value.absent(),
                Value<double> intervalDays = const Value.absent(),
                Value<double> baselinePgMl = const Value.absent(),
                Value<AdministrationRoute> preferredRoute =
                    const Value.absent(),
                Value<bool> stealthMode = const Value.absent(),
                Value<AppThemePreference> themeMode = const Value.absent(),
                Value<bool> remindersEnabled = const Value.absent(),
                Value<int> reminderMinutesFromMidnight = const Value.absent(),
              }) => RegimenSettingsTableCompanion(
                id: id,
                displayUnit: displayUnit,
                defaultEster: defaultEster,
                defaultDoseMg: defaultDoseMg,
                intervalDays: intervalDays,
                baselinePgMl: baselinePgMl,
                preferredRoute: preferredRoute,
                stealthMode: stealthMode,
                themeMode: themeMode,
                remindersEnabled: remindersEnabled,
                reminderMinutesFromMidnight: reminderMinutesFromMidnight,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<ConcentrationUnit> displayUnit = const Value.absent(),
                Value<EstradiolEster> defaultEster = const Value.absent(),
                Value<double> defaultDoseMg = const Value.absent(),
                Value<double> intervalDays = const Value.absent(),
                Value<double> baselinePgMl = const Value.absent(),
                Value<AdministrationRoute> preferredRoute =
                    const Value.absent(),
                Value<bool> stealthMode = const Value.absent(),
                Value<AppThemePreference> themeMode = const Value.absent(),
                Value<bool> remindersEnabled = const Value.absent(),
                Value<int> reminderMinutesFromMidnight = const Value.absent(),
              }) => RegimenSettingsTableCompanion.insert(
                id: id,
                displayUnit: displayUnit,
                defaultEster: defaultEster,
                defaultDoseMg: defaultDoseMg,
                intervalDays: intervalDays,
                baselinePgMl: baselinePgMl,
                preferredRoute: preferredRoute,
                stealthMode: stealthMode,
                themeMode: themeMode,
                remindersEnabled: remindersEnabled,
                reminderMinutesFromMidnight: reminderMinutesFromMidnight,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RegimenSettingsTableTable, RegimenSettings>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $RegimenSettingsTableTable,
                    RegimenSettings
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RegimenSettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RegimenSettingsTableTable,
      RegimenSettings,
      $$RegimenSettingsTableTableFilterComposer,
      $$RegimenSettingsTableTableOrderingComposer,
      $$RegimenSettingsTableTableAnnotationComposer,
      $$RegimenSettingsTableTableCreateCompanionBuilder,
      $$RegimenSettingsTableTableUpdateCompanionBuilder,
      (
        RegimenSettings,
        BaseReferences<
          _$AppDatabase,
          $RegimenSettingsTableTable,
          RegimenSettings
        >,
      ),
      RegimenSettings,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$VialsTableTableManager get vials =>
      $$VialsTableTableManager(_db, _db.vials);
  $$InjectionsTableTableManager get injections =>
      $$InjectionsTableTableManager(_db, _db.injections);
  $$LabResultsTableTableManager get labResults =>
      $$LabResultsTableTableManager(_db, _db.labResults);
  $$CheckInsTableTableManager get checkIns =>
      $$CheckInsTableTableManager(_db, _db.checkIns);
  $$RegimenSettingsTableTableTableManager get regimenSettingsTable =>
      $$RegimenSettingsTableTableTableManager(_db, _db.regimenSettingsTable);
}
