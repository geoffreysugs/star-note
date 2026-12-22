// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_database.dart';

// ignore_for_file: type=lint
class $UserSitesTable extends UserSites
    with TableInfo<$UserSitesTable, UserSiteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserSitesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latitudeDegMeta = const VerificationMeta(
    'latitudeDeg',
  );
  @override
  late final GeneratedColumn<double> latitudeDeg = GeneratedColumn<double>(
    'latitude_deg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _longitudeDegMeta = const VerificationMeta(
    'longitudeDeg',
  );
  @override
  late final GeneratedColumn<double> longitudeDeg = GeneratedColumn<double>(
    'longitude_deg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _elevationMMeta = const VerificationMeta(
    'elevationM',
  );
  @override
  late final GeneratedColumn<double> elevationM = GeneratedColumn<double>(
    'elevation_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timeZoneIdMeta = const VerificationMeta(
    'timeZoneId',
  );
  @override
  late final GeneratedColumn<String> timeZoneId = GeneratedColumn<String>(
    'time_zone_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timeZoneManualMeta = const VerificationMeta(
    'timeZoneManual',
  );
  @override
  late final GeneratedColumn<bool> timeZoneManual = GeneratedColumn<bool>(
    'time_zone_manual',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("time_zone_manual" IN (0, 1))',
    ),
    defaultValue: const Constant<bool>(false),
  );
  static const VerificationMeta _unknownTimeZoneIdMeta = const VerificationMeta(
    'unknownTimeZoneId',
  );
  @override
  late final GeneratedColumn<String> unknownTimeZoneId =
      GeneratedColumn<String>(
        'unknown_time_zone_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _horizonJsonMeta = const VerificationMeta(
    'horizonJson',
  );
  @override
  late final GeneratedColumn<String> horizonJson = GeneratedColumn<String>(
    'horizon_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _skyOverrideMeta = const VerificationMeta(
    'skyOverride',
  );
  @override
  late final GeneratedColumn<String> skyOverride = GeneratedColumn<String>(
    'sky_override',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant<int>(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    latitudeDeg,
    longitudeDeg,
    elevationM,
    timeZoneId,
    timeZoneManual,
    unknownTimeZoneId,
    horizonJson,
    skyOverride,
    sortOrder,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_sites';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserSiteRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('latitude_deg')) {
      context.handle(
        _latitudeDegMeta,
        latitudeDeg.isAcceptableOrUnknown(
          data['latitude_deg']!,
          _latitudeDegMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_latitudeDegMeta);
    }
    if (data.containsKey('longitude_deg')) {
      context.handle(
        _longitudeDegMeta,
        longitudeDeg.isAcceptableOrUnknown(
          data['longitude_deg']!,
          _longitudeDegMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_longitudeDegMeta);
    }
    if (data.containsKey('elevation_m')) {
      context.handle(
        _elevationMMeta,
        elevationM.isAcceptableOrUnknown(data['elevation_m']!, _elevationMMeta),
      );
    } else if (isInserting) {
      context.missing(_elevationMMeta);
    }
    if (data.containsKey('time_zone_id')) {
      context.handle(
        _timeZoneIdMeta,
        timeZoneId.isAcceptableOrUnknown(
          data['time_zone_id']!,
          _timeZoneIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_timeZoneIdMeta);
    }
    if (data.containsKey('time_zone_manual')) {
      context.handle(
        _timeZoneManualMeta,
        timeZoneManual.isAcceptableOrUnknown(
          data['time_zone_manual']!,
          _timeZoneManualMeta,
        ),
      );
    }
    if (data.containsKey('unknown_time_zone_id')) {
      context.handle(
        _unknownTimeZoneIdMeta,
        unknownTimeZoneId.isAcceptableOrUnknown(
          data['unknown_time_zone_id']!,
          _unknownTimeZoneIdMeta,
        ),
      );
    }
    if (data.containsKey('horizon_json')) {
      context.handle(
        _horizonJsonMeta,
        horizonJson.isAcceptableOrUnknown(
          data['horizon_json']!,
          _horizonJsonMeta,
        ),
      );
    }
    if (data.containsKey('sky_override')) {
      context.handle(
        _skyOverrideMeta,
        skyOverride.isAcceptableOrUnknown(
          data['sky_override']!,
          _skyOverrideMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserSiteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserSiteRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      latitudeDeg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude_deg'],
      )!,
      longitudeDeg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude_deg'],
      )!,
      elevationM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}elevation_m'],
      )!,
      timeZoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time_zone_id'],
      )!,
      timeZoneManual: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}time_zone_manual'],
      )!,
      unknownTimeZoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unknown_time_zone_id'],
      ),
      horizonJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}horizon_json'],
      ),
      skyOverride: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sky_override'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $UserSitesTable createAlias(String alias) {
    return $UserSitesTable(attachedDatabase, alias);
  }
}

class UserSiteRow extends DataClass implements Insertable<UserSiteRow> {
  final String id;
  final String name;
  final double latitudeDeg;
  final double longitudeDeg;
  final double elevationM;
  final String timeZoneId;
  final bool timeZoneManual;
  final String? unknownTimeZoneId;

  /// Optional JSON-encoded [HorizonProfile] (azimuth → obstruction altitude).
  final String? horizonJson;

  /// Sky brightness set by the user (`bortle:4`, `sqm:21.3`); null uses the
  /// light-pollution atlas.
  final String? skyOverride;
  final int sortOrder;

  /// Last modification timestamp in UTC epoch milliseconds.
  final int updatedAt;

  /// Soft-delete tombstone in UTC epoch milliseconds; null while active.
  final int? deletedAt;
  const UserSiteRow({
    required this.id,
    required this.name,
    required this.latitudeDeg,
    required this.longitudeDeg,
    required this.elevationM,
    required this.timeZoneId,
    required this.timeZoneManual,
    this.unknownTimeZoneId,
    this.horizonJson,
    this.skyOverride,
    required this.sortOrder,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['latitude_deg'] = Variable<double>(latitudeDeg);
    map['longitude_deg'] = Variable<double>(longitudeDeg);
    map['elevation_m'] = Variable<double>(elevationM);
    map['time_zone_id'] = Variable<String>(timeZoneId);
    map['time_zone_manual'] = Variable<bool>(timeZoneManual);
    if (!nullToAbsent || unknownTimeZoneId != null) {
      map['unknown_time_zone_id'] = Variable<String>(unknownTimeZoneId);
    }
    if (!nullToAbsent || horizonJson != null) {
      map['horizon_json'] = Variable<String>(horizonJson);
    }
    if (!nullToAbsent || skyOverride != null) {
      map['sky_override'] = Variable<String>(skyOverride);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    return map;
  }

  UserSitesCompanion toCompanion(bool nullToAbsent) {
    return UserSitesCompanion(
      id: Value(id),
      name: Value(name),
      latitudeDeg: Value(latitudeDeg),
      longitudeDeg: Value(longitudeDeg),
      elevationM: Value(elevationM),
      timeZoneId: Value(timeZoneId),
      timeZoneManual: Value(timeZoneManual),
      unknownTimeZoneId: unknownTimeZoneId == null && nullToAbsent
          ? const Value.absent()
          : Value(unknownTimeZoneId),
      horizonJson: horizonJson == null && nullToAbsent
          ? const Value.absent()
          : Value(horizonJson),
      skyOverride: skyOverride == null && nullToAbsent
          ? const Value.absent()
          : Value(skyOverride),
      sortOrder: Value(sortOrder),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory UserSiteRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserSiteRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      latitudeDeg: serializer.fromJson<double>(json['latitudeDeg']),
      longitudeDeg: serializer.fromJson<double>(json['longitudeDeg']),
      elevationM: serializer.fromJson<double>(json['elevationM']),
      timeZoneId: serializer.fromJson<String>(json['timeZoneId']),
      timeZoneManual: serializer.fromJson<bool>(json['timeZoneManual']),
      unknownTimeZoneId: serializer.fromJson<String?>(
        json['unknownTimeZoneId'],
      ),
      horizonJson: serializer.fromJson<String?>(json['horizonJson']),
      skyOverride: serializer.fromJson<String?>(json['skyOverride']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'latitudeDeg': serializer.toJson<double>(latitudeDeg),
      'longitudeDeg': serializer.toJson<double>(longitudeDeg),
      'elevationM': serializer.toJson<double>(elevationM),
      'timeZoneId': serializer.toJson<String>(timeZoneId),
      'timeZoneManual': serializer.toJson<bool>(timeZoneManual),
      'unknownTimeZoneId': serializer.toJson<String?>(unknownTimeZoneId),
      'horizonJson': serializer.toJson<String?>(horizonJson),
      'skyOverride': serializer.toJson<String?>(skyOverride),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
    };
  }

  UserSiteRow copyWith({
    String? id,
    String? name,
    double? latitudeDeg,
    double? longitudeDeg,
    double? elevationM,
    String? timeZoneId,
    bool? timeZoneManual,
    Value<String?> unknownTimeZoneId = const Value.absent(),
    Value<String?> horizonJson = const Value.absent(),
    Value<String?> skyOverride = const Value.absent(),
    int? sortOrder,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
  }) => UserSiteRow(
    id: id ?? this.id,
    name: name ?? this.name,
    latitudeDeg: latitudeDeg ?? this.latitudeDeg,
    longitudeDeg: longitudeDeg ?? this.longitudeDeg,
    elevationM: elevationM ?? this.elevationM,
    timeZoneId: timeZoneId ?? this.timeZoneId,
    timeZoneManual: timeZoneManual ?? this.timeZoneManual,
    unknownTimeZoneId: unknownTimeZoneId.present
        ? unknownTimeZoneId.value
        : this.unknownTimeZoneId,
    horizonJson: horizonJson.present ? horizonJson.value : this.horizonJson,
    skyOverride: skyOverride.present ? skyOverride.value : this.skyOverride,
    sortOrder: sortOrder ?? this.sortOrder,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  UserSiteRow copyWithCompanion(UserSitesCompanion data) {
    return UserSiteRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      latitudeDeg: data.latitudeDeg.present
          ? data.latitudeDeg.value
          : this.latitudeDeg,
      longitudeDeg: data.longitudeDeg.present
          ? data.longitudeDeg.value
          : this.longitudeDeg,
      elevationM: data.elevationM.present
          ? data.elevationM.value
          : this.elevationM,
      timeZoneId: data.timeZoneId.present
          ? data.timeZoneId.value
          : this.timeZoneId,
      timeZoneManual: data.timeZoneManual.present
          ? data.timeZoneManual.value
          : this.timeZoneManual,
      unknownTimeZoneId: data.unknownTimeZoneId.present
          ? data.unknownTimeZoneId.value
          : this.unknownTimeZoneId,
      horizonJson: data.horizonJson.present
          ? data.horizonJson.value
          : this.horizonJson,
      skyOverride: data.skyOverride.present
          ? data.skyOverride.value
          : this.skyOverride,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserSiteRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('latitudeDeg: $latitudeDeg, ')
          ..write('longitudeDeg: $longitudeDeg, ')
          ..write('elevationM: $elevationM, ')
          ..write('timeZoneId: $timeZoneId, ')
          ..write('timeZoneManual: $timeZoneManual, ')
          ..write('unknownTimeZoneId: $unknownTimeZoneId, ')
          ..write('horizonJson: $horizonJson, ')
          ..write('skyOverride: $skyOverride, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    latitudeDeg,
    longitudeDeg,
    elevationM,
    timeZoneId,
    timeZoneManual,
    unknownTimeZoneId,
    horizonJson,
    skyOverride,
    sortOrder,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserSiteRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.latitudeDeg == this.latitudeDeg &&
          other.longitudeDeg == this.longitudeDeg &&
          other.elevationM == this.elevationM &&
          other.timeZoneId == this.timeZoneId &&
          other.timeZoneManual == this.timeZoneManual &&
          other.unknownTimeZoneId == this.unknownTimeZoneId &&
          other.horizonJson == this.horizonJson &&
          other.skyOverride == this.skyOverride &&
          other.sortOrder == this.sortOrder &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class UserSitesCompanion extends UpdateCompanion<UserSiteRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<double> latitudeDeg;
  final Value<double> longitudeDeg;
  final Value<double> elevationM;
  final Value<String> timeZoneId;
  final Value<bool> timeZoneManual;
  final Value<String?> unknownTimeZoneId;
  final Value<String?> horizonJson;
  final Value<String?> skyOverride;
  final Value<int> sortOrder;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowid;
  const UserSitesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.latitudeDeg = const Value.absent(),
    this.longitudeDeg = const Value.absent(),
    this.elevationM = const Value.absent(),
    this.timeZoneId = const Value.absent(),
    this.timeZoneManual = const Value.absent(),
    this.unknownTimeZoneId = const Value.absent(),
    this.horizonJson = const Value.absent(),
    this.skyOverride = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserSitesCompanion.insert({
    required String id,
    required String name,
    required double latitudeDeg,
    required double longitudeDeg,
    required double elevationM,
    required String timeZoneId,
    this.timeZoneManual = const Value.absent(),
    this.unknownTimeZoneId = const Value.absent(),
    this.horizonJson = const Value.absent(),
    this.skyOverride = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       latitudeDeg = Value(latitudeDeg),
       longitudeDeg = Value(longitudeDeg),
       elevationM = Value(elevationM),
       timeZoneId = Value(timeZoneId),
       updatedAt = Value(updatedAt);
  static Insertable<UserSiteRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<double>? latitudeDeg,
    Expression<double>? longitudeDeg,
    Expression<double>? elevationM,
    Expression<String>? timeZoneId,
    Expression<bool>? timeZoneManual,
    Expression<String>? unknownTimeZoneId,
    Expression<String>? horizonJson,
    Expression<String>? skyOverride,
    Expression<int>? sortOrder,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (latitudeDeg != null) 'latitude_deg': latitudeDeg,
      if (longitudeDeg != null) 'longitude_deg': longitudeDeg,
      if (elevationM != null) 'elevation_m': elevationM,
      if (timeZoneId != null) 'time_zone_id': timeZoneId,
      if (timeZoneManual != null) 'time_zone_manual': timeZoneManual,
      if (unknownTimeZoneId != null) 'unknown_time_zone_id': unknownTimeZoneId,
      if (horizonJson != null) 'horizon_json': horizonJson,
      if (skyOverride != null) 'sky_override': skyOverride,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserSitesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<double>? latitudeDeg,
    Value<double>? longitudeDeg,
    Value<double>? elevationM,
    Value<String>? timeZoneId,
    Value<bool>? timeZoneManual,
    Value<String?>? unknownTimeZoneId,
    Value<String?>? horizonJson,
    Value<String?>? skyOverride,
    Value<int>? sortOrder,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? rowid,
  }) {
    return UserSitesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      latitudeDeg: latitudeDeg ?? this.latitudeDeg,
      longitudeDeg: longitudeDeg ?? this.longitudeDeg,
      elevationM: elevationM ?? this.elevationM,
      timeZoneId: timeZoneId ?? this.timeZoneId,
      timeZoneManual: timeZoneManual ?? this.timeZoneManual,
      unknownTimeZoneId: unknownTimeZoneId ?? this.unknownTimeZoneId,
      horizonJson: horizonJson ?? this.horizonJson,
      skyOverride: skyOverride ?? this.skyOverride,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (latitudeDeg.present) {
      map['latitude_deg'] = Variable<double>(latitudeDeg.value);
    }
    if (longitudeDeg.present) {
      map['longitude_deg'] = Variable<double>(longitudeDeg.value);
    }
    if (elevationM.present) {
      map['elevation_m'] = Variable<double>(elevationM.value);
    }
    if (timeZoneId.present) {
      map['time_zone_id'] = Variable<String>(timeZoneId.value);
    }
    if (timeZoneManual.present) {
      map['time_zone_manual'] = Variable<bool>(timeZoneManual.value);
    }
    if (unknownTimeZoneId.present) {
      map['unknown_time_zone_id'] = Variable<String>(unknownTimeZoneId.value);
    }
    if (horizonJson.present) {
      map['horizon_json'] = Variable<String>(horizonJson.value);
    }
    if (skyOverride.present) {
      map['sky_override'] = Variable<String>(skyOverride.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserSitesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('latitudeDeg: $latitudeDeg, ')
          ..write('longitudeDeg: $longitudeDeg, ')
          ..write('elevationM: $elevationM, ')
          ..write('timeZoneId: $timeZoneId, ')
          ..write('timeZoneManual: $timeZoneManual, ')
          ..write('unknownTimeZoneId: $unknownTimeZoneId, ')
          ..write('horizonJson: $horizonJson, ')
          ..write('skyOverride: $skyOverride, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserEquipmentTable extends UserEquipment
    with TableInfo<$UserEquipmentTable, UserEquipmentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserEquipmentTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _opticsKindMeta = const VerificationMeta(
    'opticsKind',
  );
  @override
  late final GeneratedColumn<String> opticsKind = GeneratedColumn<String>(
    'optics_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _apertureMmMeta = const VerificationMeta(
    'apertureMm',
  );
  @override
  late final GeneratedColumn<double> apertureMm = GeneratedColumn<double>(
    'aperture_mm',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _magnificationMeta = const VerificationMeta(
    'magnification',
  );
  @override
  late final GeneratedColumn<double> magnification = GeneratedColumn<double>(
    'magnification',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _focalLengthMmMeta = const VerificationMeta(
    'focalLengthMm',
  );
  @override
  late final GeneratedColumn<double> focalLengthMm = GeneratedColumn<double>(
    'focal_length_mm',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lightLossMagMeta = const VerificationMeta(
    'lightLossMag',
  );
  @override
  late final GeneratedColumn<double> lightLossMag = GeneratedColumn<double>(
    'light_loss_mag',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eyepiecesJsonMeta = const VerificationMeta(
    'eyepiecesJson',
  );
  @override
  late final GeneratedColumn<String> eyepiecesJson = GeneratedColumn<String>(
    'eyepieces_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant<String>('[]'),
  );
  static const VerificationMeta _cameraJsonMeta = const VerificationMeta(
    'cameraJson',
  );
  @override
  late final GeneratedColumn<String> cameraJson = GeneratedColumn<String>(
    'camera_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hasEquatorialMountMeta =
      const VerificationMeta('hasEquatorialMount');
  @override
  late final GeneratedColumn<bool> hasEquatorialMount = GeneratedColumn<bool>(
    'has_equatorial_mount',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_equatorial_mount" IN (0, 1))',
    ),
    defaultValue: const Constant<bool>(false),
  );
  static const VerificationMeta _hasGuiderMeta = const VerificationMeta(
    'hasGuider',
  );
  @override
  late final GeneratedColumn<bool> hasGuider = GeneratedColumn<bool>(
    'has_guider',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_guider" IN (0, 1))',
    ),
    defaultValue: const Constant<bool>(false),
  );
  static const VerificationMeta _filtersJsonMeta = const VerificationMeta(
    'filtersJson',
  );
  @override
  late final GeneratedColumn<String> filtersJson = GeneratedColumn<String>(
    'filters_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant<String>('[]'),
  );
  static const VerificationMeta _spectrographMeta = const VerificationMeta(
    'spectrograph',
  );
  @override
  late final GeneratedColumn<String> spectrograph = GeneratedColumn<String>(
    'spectrograph',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant<String>('none'),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant<int>(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    opticsKind,
    apertureMm,
    magnification,
    focalLengthMm,
    lightLossMag,
    eyepiecesJson,
    cameraJson,
    hasEquatorialMount,
    hasGuider,
    filtersJson,
    spectrograph,
    sortOrder,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_equipment';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserEquipmentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('optics_kind')) {
      context.handle(
        _opticsKindMeta,
        opticsKind.isAcceptableOrUnknown(data['optics_kind']!, _opticsKindMeta),
      );
    } else if (isInserting) {
      context.missing(_opticsKindMeta);
    }
    if (data.containsKey('aperture_mm')) {
      context.handle(
        _apertureMmMeta,
        apertureMm.isAcceptableOrUnknown(data['aperture_mm']!, _apertureMmMeta),
      );
    }
    if (data.containsKey('magnification')) {
      context.handle(
        _magnificationMeta,
        magnification.isAcceptableOrUnknown(
          data['magnification']!,
          _magnificationMeta,
        ),
      );
    }
    if (data.containsKey('focal_length_mm')) {
      context.handle(
        _focalLengthMmMeta,
        focalLengthMm.isAcceptableOrUnknown(
          data['focal_length_mm']!,
          _focalLengthMmMeta,
        ),
      );
    }
    if (data.containsKey('light_loss_mag')) {
      context.handle(
        _lightLossMagMeta,
        lightLossMag.isAcceptableOrUnknown(
          data['light_loss_mag']!,
          _lightLossMagMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lightLossMagMeta);
    }
    if (data.containsKey('eyepieces_json')) {
      context.handle(
        _eyepiecesJsonMeta,
        eyepiecesJson.isAcceptableOrUnknown(
          data['eyepieces_json']!,
          _eyepiecesJsonMeta,
        ),
      );
    }
    if (data.containsKey('camera_json')) {
      context.handle(
        _cameraJsonMeta,
        cameraJson.isAcceptableOrUnknown(data['camera_json']!, _cameraJsonMeta),
      );
    }
    if (data.containsKey('has_equatorial_mount')) {
      context.handle(
        _hasEquatorialMountMeta,
        hasEquatorialMount.isAcceptableOrUnknown(
          data['has_equatorial_mount']!,
          _hasEquatorialMountMeta,
        ),
      );
    }
    if (data.containsKey('has_guider')) {
      context.handle(
        _hasGuiderMeta,
        hasGuider.isAcceptableOrUnknown(data['has_guider']!, _hasGuiderMeta),
      );
    }
    if (data.containsKey('filters_json')) {
      context.handle(
        _filtersJsonMeta,
        filtersJson.isAcceptableOrUnknown(
          data['filters_json']!,
          _filtersJsonMeta,
        ),
      );
    }
    if (data.containsKey('spectrograph')) {
      context.handle(
        _spectrographMeta,
        spectrograph.isAcceptableOrUnknown(
          data['spectrograph']!,
          _spectrographMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserEquipmentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserEquipmentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      opticsKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}optics_kind'],
      )!,
      apertureMm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}aperture_mm'],
      ),
      magnification: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}magnification'],
      ),
      focalLengthMm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}focal_length_mm'],
      ),
      lightLossMag: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}light_loss_mag'],
      )!,
      eyepiecesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}eyepieces_json'],
      )!,
      cameraJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}camera_json'],
      ),
      hasEquatorialMount: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_equatorial_mount'],
      )!,
      hasGuider: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_guider'],
      )!,
      filtersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}filters_json'],
      )!,
      spectrograph: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}spectrograph'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $UserEquipmentTable createAlias(String alias) {
    return $UserEquipmentTable(attachedDatabase, alias);
  }
}

class UserEquipmentRow extends DataClass
    implements Insertable<UserEquipmentRow> {
  final String id;
  final String name;
  final String opticsKind;
  final double? apertureMm;
  final double? magnification;
  final double? focalLengthMm;
  final double lightLossMag;

  /// JSON array of eyepiece focal lengths in millimetres.
  final String eyepiecesJson;

  /// Optional JSON object encoding [CameraSpec].
  final String? cameraJson;
  final bool hasEquatorialMount;
  final bool hasGuider;

  /// JSON array of [ObservingFilter] enum names.
  final String filtersJson;
  final String spectrograph;
  final int sortOrder;

  /// Last modification timestamp in UTC epoch milliseconds.
  final int updatedAt;

  /// Soft-delete tombstone in UTC epoch milliseconds; null while active.
  final int? deletedAt;
  const UserEquipmentRow({
    required this.id,
    required this.name,
    required this.opticsKind,
    this.apertureMm,
    this.magnification,
    this.focalLengthMm,
    required this.lightLossMag,
    required this.eyepiecesJson,
    this.cameraJson,
    required this.hasEquatorialMount,
    required this.hasGuider,
    required this.filtersJson,
    required this.spectrograph,
    required this.sortOrder,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['optics_kind'] = Variable<String>(opticsKind);
    if (!nullToAbsent || apertureMm != null) {
      map['aperture_mm'] = Variable<double>(apertureMm);
    }
    if (!nullToAbsent || magnification != null) {
      map['magnification'] = Variable<double>(magnification);
    }
    if (!nullToAbsent || focalLengthMm != null) {
      map['focal_length_mm'] = Variable<double>(focalLengthMm);
    }
    map['light_loss_mag'] = Variable<double>(lightLossMag);
    map['eyepieces_json'] = Variable<String>(eyepiecesJson);
    if (!nullToAbsent || cameraJson != null) {
      map['camera_json'] = Variable<String>(cameraJson);
    }
    map['has_equatorial_mount'] = Variable<bool>(hasEquatorialMount);
    map['has_guider'] = Variable<bool>(hasGuider);
    map['filters_json'] = Variable<String>(filtersJson);
    map['spectrograph'] = Variable<String>(spectrograph);
    map['sort_order'] = Variable<int>(sortOrder);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    return map;
  }

  UserEquipmentCompanion toCompanion(bool nullToAbsent) {
    return UserEquipmentCompanion(
      id: Value(id),
      name: Value(name),
      opticsKind: Value(opticsKind),
      apertureMm: apertureMm == null && nullToAbsent
          ? const Value.absent()
          : Value(apertureMm),
      magnification: magnification == null && nullToAbsent
          ? const Value.absent()
          : Value(magnification),
      focalLengthMm: focalLengthMm == null && nullToAbsent
          ? const Value.absent()
          : Value(focalLengthMm),
      lightLossMag: Value(lightLossMag),
      eyepiecesJson: Value(eyepiecesJson),
      cameraJson: cameraJson == null && nullToAbsent
          ? const Value.absent()
          : Value(cameraJson),
      hasEquatorialMount: Value(hasEquatorialMount),
      hasGuider: Value(hasGuider),
      filtersJson: Value(filtersJson),
      spectrograph: Value(spectrograph),
      sortOrder: Value(sortOrder),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory UserEquipmentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserEquipmentRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      opticsKind: serializer.fromJson<String>(json['opticsKind']),
      apertureMm: serializer.fromJson<double?>(json['apertureMm']),
      magnification: serializer.fromJson<double?>(json['magnification']),
      focalLengthMm: serializer.fromJson<double?>(json['focalLengthMm']),
      lightLossMag: serializer.fromJson<double>(json['lightLossMag']),
      eyepiecesJson: serializer.fromJson<String>(json['eyepiecesJson']),
      cameraJson: serializer.fromJson<String?>(json['cameraJson']),
      hasEquatorialMount: serializer.fromJson<bool>(json['hasEquatorialMount']),
      hasGuider: serializer.fromJson<bool>(json['hasGuider']),
      filtersJson: serializer.fromJson<String>(json['filtersJson']),
      spectrograph: serializer.fromJson<String>(json['spectrograph']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'opticsKind': serializer.toJson<String>(opticsKind),
      'apertureMm': serializer.toJson<double?>(apertureMm),
      'magnification': serializer.toJson<double?>(magnification),
      'focalLengthMm': serializer.toJson<double?>(focalLengthMm),
      'lightLossMag': serializer.toJson<double>(lightLossMag),
      'eyepiecesJson': serializer.toJson<String>(eyepiecesJson),
      'cameraJson': serializer.toJson<String?>(cameraJson),
      'hasEquatorialMount': serializer.toJson<bool>(hasEquatorialMount),
      'hasGuider': serializer.toJson<bool>(hasGuider),
      'filtersJson': serializer.toJson<String>(filtersJson),
      'spectrograph': serializer.toJson<String>(spectrograph),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
    };
  }

  UserEquipmentRow copyWith({
    String? id,
    String? name,
    String? opticsKind,
    Value<double?> apertureMm = const Value.absent(),
    Value<double?> magnification = const Value.absent(),
    Value<double?> focalLengthMm = const Value.absent(),
    double? lightLossMag,
    String? eyepiecesJson,
    Value<String?> cameraJson = const Value.absent(),
    bool? hasEquatorialMount,
    bool? hasGuider,
    String? filtersJson,
    String? spectrograph,
    int? sortOrder,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
  }) => UserEquipmentRow(
    id: id ?? this.id,
    name: name ?? this.name,
    opticsKind: opticsKind ?? this.opticsKind,
    apertureMm: apertureMm.present ? apertureMm.value : this.apertureMm,
    magnification: magnification.present
        ? magnification.value
        : this.magnification,
    focalLengthMm: focalLengthMm.present
        ? focalLengthMm.value
        : this.focalLengthMm,
    lightLossMag: lightLossMag ?? this.lightLossMag,
    eyepiecesJson: eyepiecesJson ?? this.eyepiecesJson,
    cameraJson: cameraJson.present ? cameraJson.value : this.cameraJson,
    hasEquatorialMount: hasEquatorialMount ?? this.hasEquatorialMount,
    hasGuider: hasGuider ?? this.hasGuider,
    filtersJson: filtersJson ?? this.filtersJson,
    spectrograph: spectrograph ?? this.spectrograph,
    sortOrder: sortOrder ?? this.sortOrder,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  UserEquipmentRow copyWithCompanion(UserEquipmentCompanion data) {
    return UserEquipmentRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      opticsKind: data.opticsKind.present
          ? data.opticsKind.value
          : this.opticsKind,
      apertureMm: data.apertureMm.present
          ? data.apertureMm.value
          : this.apertureMm,
      magnification: data.magnification.present
          ? data.magnification.value
          : this.magnification,
      focalLengthMm: data.focalLengthMm.present
          ? data.focalLengthMm.value
          : this.focalLengthMm,
      lightLossMag: data.lightLossMag.present
          ? data.lightLossMag.value
          : this.lightLossMag,
      eyepiecesJson: data.eyepiecesJson.present
          ? data.eyepiecesJson.value
          : this.eyepiecesJson,
      cameraJson: data.cameraJson.present
          ? data.cameraJson.value
          : this.cameraJson,
      hasEquatorialMount: data.hasEquatorialMount.present
          ? data.hasEquatorialMount.value
          : this.hasEquatorialMount,
      hasGuider: data.hasGuider.present ? data.hasGuider.value : this.hasGuider,
      filtersJson: data.filtersJson.present
          ? data.filtersJson.value
          : this.filtersJson,
      spectrograph: data.spectrograph.present
          ? data.spectrograph.value
          : this.spectrograph,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserEquipmentRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('opticsKind: $opticsKind, ')
          ..write('apertureMm: $apertureMm, ')
          ..write('magnification: $magnification, ')
          ..write('focalLengthMm: $focalLengthMm, ')
          ..write('lightLossMag: $lightLossMag, ')
          ..write('eyepiecesJson: $eyepiecesJson, ')
          ..write('cameraJson: $cameraJson, ')
          ..write('hasEquatorialMount: $hasEquatorialMount, ')
          ..write('hasGuider: $hasGuider, ')
          ..write('filtersJson: $filtersJson, ')
          ..write('spectrograph: $spectrograph, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    opticsKind,
    apertureMm,
    magnification,
    focalLengthMm,
    lightLossMag,
    eyepiecesJson,
    cameraJson,
    hasEquatorialMount,
    hasGuider,
    filtersJson,
    spectrograph,
    sortOrder,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserEquipmentRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.opticsKind == this.opticsKind &&
          other.apertureMm == this.apertureMm &&
          other.magnification == this.magnification &&
          other.focalLengthMm == this.focalLengthMm &&
          other.lightLossMag == this.lightLossMag &&
          other.eyepiecesJson == this.eyepiecesJson &&
          other.cameraJson == this.cameraJson &&
          other.hasEquatorialMount == this.hasEquatorialMount &&
          other.hasGuider == this.hasGuider &&
          other.filtersJson == this.filtersJson &&
          other.spectrograph == this.spectrograph &&
          other.sortOrder == this.sortOrder &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class UserEquipmentCompanion extends UpdateCompanion<UserEquipmentRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> opticsKind;
  final Value<double?> apertureMm;
  final Value<double?> magnification;
  final Value<double?> focalLengthMm;
  final Value<double> lightLossMag;
  final Value<String> eyepiecesJson;
  final Value<String?> cameraJson;
  final Value<bool> hasEquatorialMount;
  final Value<bool> hasGuider;
  final Value<String> filtersJson;
  final Value<String> spectrograph;
  final Value<int> sortOrder;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowid;
  const UserEquipmentCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.opticsKind = const Value.absent(),
    this.apertureMm = const Value.absent(),
    this.magnification = const Value.absent(),
    this.focalLengthMm = const Value.absent(),
    this.lightLossMag = const Value.absent(),
    this.eyepiecesJson = const Value.absent(),
    this.cameraJson = const Value.absent(),
    this.hasEquatorialMount = const Value.absent(),
    this.hasGuider = const Value.absent(),
    this.filtersJson = const Value.absent(),
    this.spectrograph = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserEquipmentCompanion.insert({
    required String id,
    required String name,
    required String opticsKind,
    this.apertureMm = const Value.absent(),
    this.magnification = const Value.absent(),
    this.focalLengthMm = const Value.absent(),
    required double lightLossMag,
    this.eyepiecesJson = const Value.absent(),
    this.cameraJson = const Value.absent(),
    this.hasEquatorialMount = const Value.absent(),
    this.hasGuider = const Value.absent(),
    this.filtersJson = const Value.absent(),
    this.spectrograph = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       opticsKind = Value(opticsKind),
       lightLossMag = Value(lightLossMag),
       updatedAt = Value(updatedAt);
  static Insertable<UserEquipmentRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? opticsKind,
    Expression<double>? apertureMm,
    Expression<double>? magnification,
    Expression<double>? focalLengthMm,
    Expression<double>? lightLossMag,
    Expression<String>? eyepiecesJson,
    Expression<String>? cameraJson,
    Expression<bool>? hasEquatorialMount,
    Expression<bool>? hasGuider,
    Expression<String>? filtersJson,
    Expression<String>? spectrograph,
    Expression<int>? sortOrder,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (opticsKind != null) 'optics_kind': opticsKind,
      if (apertureMm != null) 'aperture_mm': apertureMm,
      if (magnification != null) 'magnification': magnification,
      if (focalLengthMm != null) 'focal_length_mm': focalLengthMm,
      if (lightLossMag != null) 'light_loss_mag': lightLossMag,
      if (eyepiecesJson != null) 'eyepieces_json': eyepiecesJson,
      if (cameraJson != null) 'camera_json': cameraJson,
      if (hasEquatorialMount != null)
        'has_equatorial_mount': hasEquatorialMount,
      if (hasGuider != null) 'has_guider': hasGuider,
      if (filtersJson != null) 'filters_json': filtersJson,
      if (spectrograph != null) 'spectrograph': spectrograph,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserEquipmentCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? opticsKind,
    Value<double?>? apertureMm,
    Value<double?>? magnification,
    Value<double?>? focalLengthMm,
    Value<double>? lightLossMag,
    Value<String>? eyepiecesJson,
    Value<String?>? cameraJson,
    Value<bool>? hasEquatorialMount,
    Value<bool>? hasGuider,
    Value<String>? filtersJson,
    Value<String>? spectrograph,
    Value<int>? sortOrder,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? rowid,
  }) {
    return UserEquipmentCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      opticsKind: opticsKind ?? this.opticsKind,
      apertureMm: apertureMm ?? this.apertureMm,
      magnification: magnification ?? this.magnification,
      focalLengthMm: focalLengthMm ?? this.focalLengthMm,
      lightLossMag: lightLossMag ?? this.lightLossMag,
      eyepiecesJson: eyepiecesJson ?? this.eyepiecesJson,
      cameraJson: cameraJson ?? this.cameraJson,
      hasEquatorialMount: hasEquatorialMount ?? this.hasEquatorialMount,
      hasGuider: hasGuider ?? this.hasGuider,
      filtersJson: filtersJson ?? this.filtersJson,
      spectrograph: spectrograph ?? this.spectrograph,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (opticsKind.present) {
      map['optics_kind'] = Variable<String>(opticsKind.value);
    }
    if (apertureMm.present) {
      map['aperture_mm'] = Variable<double>(apertureMm.value);
    }
    if (magnification.present) {
      map['magnification'] = Variable<double>(magnification.value);
    }
    if (focalLengthMm.present) {
      map['focal_length_mm'] = Variable<double>(focalLengthMm.value);
    }
    if (lightLossMag.present) {
      map['light_loss_mag'] = Variable<double>(lightLossMag.value);
    }
    if (eyepiecesJson.present) {
      map['eyepieces_json'] = Variable<String>(eyepiecesJson.value);
    }
    if (cameraJson.present) {
      map['camera_json'] = Variable<String>(cameraJson.value);
    }
    if (hasEquatorialMount.present) {
      map['has_equatorial_mount'] = Variable<bool>(hasEquatorialMount.value);
    }
    if (hasGuider.present) {
      map['has_guider'] = Variable<bool>(hasGuider.value);
    }
    if (filtersJson.present) {
      map['filters_json'] = Variable<String>(filtersJson.value);
    }
    if (spectrograph.present) {
      map['spectrograph'] = Variable<String>(spectrograph.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserEquipmentCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('opticsKind: $opticsKind, ')
          ..write('apertureMm: $apertureMm, ')
          ..write('magnification: $magnification, ')
          ..write('focalLengthMm: $focalLengthMm, ')
          ..write('lightLossMag: $lightLossMag, ')
          ..write('eyepiecesJson: $eyepiecesJson, ')
          ..write('cameraJson: $cameraJson, ')
          ..write('hasEquatorialMount: $hasEquatorialMount, ')
          ..write('hasGuider: $hasGuider, ')
          ..write('filtersJson: $filtersJson, ')
          ..write('spectrograph: $spectrograph, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserDisplaySettingsTable extends UserDisplaySettings
    with TableInfo<$UserDisplaySettingsTable, UserDisplaySettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserDisplaySettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appearanceMeta = const VerificationMeta(
    'appearance',
  );
  @override
  late final GeneratedColumn<String> appearance = GeneratedColumn<String>(
    'appearance',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _redBrightnessMeta = const VerificationMeta(
    'redBrightness',
  );
  @override
  late final GeneratedColumn<double> redBrightness = GeneratedColumn<double>(
    'red_brightness',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _textSizeMeta = const VerificationMeta(
    'textSize',
  );
  @override
  late final GeneratedColumn<String> textSize = GeneratedColumn<String>(
    'text_size',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastNonRedAppearanceMeta =
      const VerificationMeta('lastNonRedAppearance');
  @override
  late final GeneratedColumn<String> lastNonRedAppearance =
      GeneratedColumn<String>(
        'last_non_red_appearance',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _weatherForecastEnabledMeta =
      const VerificationMeta('weatherForecastEnabled');
  @override
  late final GeneratedColumn<bool> weatherForecastEnabled =
      GeneratedColumn<bool>(
        'weather_forecast_enabled',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("weather_forecast_enabled" IN (0, 1))',
        ),
        defaultValue: const Constant<bool>(true),
      );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    appearance,
    redBrightness,
    textSize,
    lastNonRedAppearance,
    weatherForecastEnabled,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_display_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserDisplaySettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('appearance')) {
      context.handle(
        _appearanceMeta,
        appearance.isAcceptableOrUnknown(data['appearance']!, _appearanceMeta),
      );
    } else if (isInserting) {
      context.missing(_appearanceMeta);
    }
    if (data.containsKey('red_brightness')) {
      context.handle(
        _redBrightnessMeta,
        redBrightness.isAcceptableOrUnknown(
          data['red_brightness']!,
          _redBrightnessMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_redBrightnessMeta);
    }
    if (data.containsKey('text_size')) {
      context.handle(
        _textSizeMeta,
        textSize.isAcceptableOrUnknown(data['text_size']!, _textSizeMeta),
      );
    } else if (isInserting) {
      context.missing(_textSizeMeta);
    }
    if (data.containsKey('last_non_red_appearance')) {
      context.handle(
        _lastNonRedAppearanceMeta,
        lastNonRedAppearance.isAcceptableOrUnknown(
          data['last_non_red_appearance']!,
          _lastNonRedAppearanceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastNonRedAppearanceMeta);
    }
    if (data.containsKey('weather_forecast_enabled')) {
      context.handle(
        _weatherForecastEnabledMeta,
        weatherForecastEnabled.isAcceptableOrUnknown(
          data['weather_forecast_enabled']!,
          _weatherForecastEnabledMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserDisplaySettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserDisplaySettingsRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      appearance: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}appearance'],
      )!,
      redBrightness: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}red_brightness'],
      )!,
      textSize: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text_size'],
      )!,
      lastNonRedAppearance: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_non_red_appearance'],
      )!,
      weatherForecastEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}weather_forecast_enabled'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $UserDisplaySettingsTable createAlias(String alias) {
    return $UserDisplaySettingsTable(attachedDatabase, alias);
  }
}

class UserDisplaySettingsRow extends DataClass
    implements Insertable<UserDisplaySettingsRow> {
  final String id;
  final String appearance;
  final double redBrightness;
  final String textSize;
  final String lastNonRedAppearance;
  final bool weatherForecastEnabled;

  /// Last modification timestamp in UTC epoch milliseconds.
  final int updatedAt;

  /// Soft-delete tombstone in UTC epoch milliseconds; null while active.
  final int? deletedAt;
  const UserDisplaySettingsRow({
    required this.id,
    required this.appearance,
    required this.redBrightness,
    required this.textSize,
    required this.lastNonRedAppearance,
    required this.weatherForecastEnabled,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['appearance'] = Variable<String>(appearance);
    map['red_brightness'] = Variable<double>(redBrightness);
    map['text_size'] = Variable<String>(textSize);
    map['last_non_red_appearance'] = Variable<String>(lastNonRedAppearance);
    map['weather_forecast_enabled'] = Variable<bool>(weatherForecastEnabled);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    return map;
  }

  UserDisplaySettingsCompanion toCompanion(bool nullToAbsent) {
    return UserDisplaySettingsCompanion(
      id: Value(id),
      appearance: Value(appearance),
      redBrightness: Value(redBrightness),
      textSize: Value(textSize),
      lastNonRedAppearance: Value(lastNonRedAppearance),
      weatherForecastEnabled: Value(weatherForecastEnabled),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory UserDisplaySettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserDisplaySettingsRow(
      id: serializer.fromJson<String>(json['id']),
      appearance: serializer.fromJson<String>(json['appearance']),
      redBrightness: serializer.fromJson<double>(json['redBrightness']),
      textSize: serializer.fromJson<String>(json['textSize']),
      lastNonRedAppearance: serializer.fromJson<String>(
        json['lastNonRedAppearance'],
      ),
      weatherForecastEnabled: serializer.fromJson<bool>(
        json['weatherForecastEnabled'],
      ),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'appearance': serializer.toJson<String>(appearance),
      'redBrightness': serializer.toJson<double>(redBrightness),
      'textSize': serializer.toJson<String>(textSize),
      'lastNonRedAppearance': serializer.toJson<String>(lastNonRedAppearance),
      'weatherForecastEnabled': serializer.toJson<bool>(weatherForecastEnabled),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
    };
  }

  UserDisplaySettingsRow copyWith({
    String? id,
    String? appearance,
    double? redBrightness,
    String? textSize,
    String? lastNonRedAppearance,
    bool? weatherForecastEnabled,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
  }) => UserDisplaySettingsRow(
    id: id ?? this.id,
    appearance: appearance ?? this.appearance,
    redBrightness: redBrightness ?? this.redBrightness,
    textSize: textSize ?? this.textSize,
    lastNonRedAppearance: lastNonRedAppearance ?? this.lastNonRedAppearance,
    weatherForecastEnabled:
        weatherForecastEnabled ?? this.weatherForecastEnabled,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  UserDisplaySettingsRow copyWithCompanion(UserDisplaySettingsCompanion data) {
    return UserDisplaySettingsRow(
      id: data.id.present ? data.id.value : this.id,
      appearance: data.appearance.present
          ? data.appearance.value
          : this.appearance,
      redBrightness: data.redBrightness.present
          ? data.redBrightness.value
          : this.redBrightness,
      textSize: data.textSize.present ? data.textSize.value : this.textSize,
      lastNonRedAppearance: data.lastNonRedAppearance.present
          ? data.lastNonRedAppearance.value
          : this.lastNonRedAppearance,
      weatherForecastEnabled: data.weatherForecastEnabled.present
          ? data.weatherForecastEnabled.value
          : this.weatherForecastEnabled,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserDisplaySettingsRow(')
          ..write('id: $id, ')
          ..write('appearance: $appearance, ')
          ..write('redBrightness: $redBrightness, ')
          ..write('textSize: $textSize, ')
          ..write('lastNonRedAppearance: $lastNonRedAppearance, ')
          ..write('weatherForecastEnabled: $weatherForecastEnabled, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    appearance,
    redBrightness,
    textSize,
    lastNonRedAppearance,
    weatherForecastEnabled,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserDisplaySettingsRow &&
          other.id == this.id &&
          other.appearance == this.appearance &&
          other.redBrightness == this.redBrightness &&
          other.textSize == this.textSize &&
          other.lastNonRedAppearance == this.lastNonRedAppearance &&
          other.weatherForecastEnabled == this.weatherForecastEnabled &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class UserDisplaySettingsCompanion
    extends UpdateCompanion<UserDisplaySettingsRow> {
  final Value<String> id;
  final Value<String> appearance;
  final Value<double> redBrightness;
  final Value<String> textSize;
  final Value<String> lastNonRedAppearance;
  final Value<bool> weatherForecastEnabled;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowid;
  const UserDisplaySettingsCompanion({
    this.id = const Value.absent(),
    this.appearance = const Value.absent(),
    this.redBrightness = const Value.absent(),
    this.textSize = const Value.absent(),
    this.lastNonRedAppearance = const Value.absent(),
    this.weatherForecastEnabled = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserDisplaySettingsCompanion.insert({
    required String id,
    required String appearance,
    required double redBrightness,
    required String textSize,
    required String lastNonRedAppearance,
    this.weatherForecastEnabled = const Value.absent(),
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       appearance = Value(appearance),
       redBrightness = Value(redBrightness),
       textSize = Value(textSize),
       lastNonRedAppearance = Value(lastNonRedAppearance),
       updatedAt = Value(updatedAt);
  static Insertable<UserDisplaySettingsRow> custom({
    Expression<String>? id,
    Expression<String>? appearance,
    Expression<double>? redBrightness,
    Expression<String>? textSize,
    Expression<String>? lastNonRedAppearance,
    Expression<bool>? weatherForecastEnabled,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (appearance != null) 'appearance': appearance,
      if (redBrightness != null) 'red_brightness': redBrightness,
      if (textSize != null) 'text_size': textSize,
      if (lastNonRedAppearance != null)
        'last_non_red_appearance': lastNonRedAppearance,
      if (weatherForecastEnabled != null)
        'weather_forecast_enabled': weatherForecastEnabled,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserDisplaySettingsCompanion copyWith({
    Value<String>? id,
    Value<String>? appearance,
    Value<double>? redBrightness,
    Value<String>? textSize,
    Value<String>? lastNonRedAppearance,
    Value<bool>? weatherForecastEnabled,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? rowid,
  }) {
    return UserDisplaySettingsCompanion(
      id: id ?? this.id,
      appearance: appearance ?? this.appearance,
      redBrightness: redBrightness ?? this.redBrightness,
      textSize: textSize ?? this.textSize,
      lastNonRedAppearance: lastNonRedAppearance ?? this.lastNonRedAppearance,
      weatherForecastEnabled:
          weatherForecastEnabled ?? this.weatherForecastEnabled,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (appearance.present) {
      map['appearance'] = Variable<String>(appearance.value);
    }
    if (redBrightness.present) {
      map['red_brightness'] = Variable<double>(redBrightness.value);
    }
    if (textSize.present) {
      map['text_size'] = Variable<String>(textSize.value);
    }
    if (lastNonRedAppearance.present) {
      map['last_non_red_appearance'] = Variable<String>(
        lastNonRedAppearance.value,
      );
    }
    if (weatherForecastEnabled.present) {
      map['weather_forecast_enabled'] = Variable<bool>(
        weatherForecastEnabled.value,
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserDisplaySettingsCompanion(')
          ..write('id: $id, ')
          ..write('appearance: $appearance, ')
          ..write('redBrightness: $redBrightness, ')
          ..write('textSize: $textSize, ')
          ..write('lastNonRedAppearance: $lastNonRedAppearance, ')
          ..write('weatherForecastEnabled: $weatherForecastEnabled, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserPreferencesTable extends UserPreferences
    with TableInfo<$UserPreferencesTable, UserPreferenceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserPreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, value, updatedAt, deletedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserPreferenceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserPreferenceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserPreferenceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $UserPreferencesTable createAlias(String alias) {
    return $UserPreferencesTable(attachedDatabase, alias);
  }
}

class UserPreferenceRow extends DataClass
    implements Insertable<UserPreferenceRow> {
  /// Preference key (primary key, serves as the record's sync `id`).
  final String id;
  final String? value;

  /// Last modification timestamp in UTC epoch milliseconds.
  final int updatedAt;

  /// Soft-delete tombstone in UTC epoch milliseconds; null while active.
  final int? deletedAt;
  const UserPreferenceRow({
    required this.id,
    this.value,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<String>(value);
    }
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    return map;
  }

  UserPreferencesCompanion toCompanion(bool nullToAbsent) {
    return UserPreferencesCompanion(
      id: Value(id),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory UserPreferenceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserPreferenceRow(
      id: serializer.fromJson<String>(json['id']),
      value: serializer.fromJson<String?>(json['value']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'value': serializer.toJson<String?>(value),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
    };
  }

  UserPreferenceRow copyWith({
    String? id,
    Value<String?> value = const Value.absent(),
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
  }) => UserPreferenceRow(
    id: id ?? this.id,
    value: value.present ? value.value : this.value,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  UserPreferenceRow copyWithCompanion(UserPreferencesCompanion data) {
    return UserPreferenceRow(
      id: data.id.present ? data.id.value : this.id,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserPreferenceRow(')
          ..write('id: $id, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, value, updatedAt, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserPreferenceRow &&
          other.id == this.id &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class UserPreferencesCompanion extends UpdateCompanion<UserPreferenceRow> {
  final Value<String> id;
  final Value<String?> value;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowid;
  const UserPreferencesCompanion({
    this.id = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserPreferencesCompanion.insert({
    required String id,
    this.value = const Value.absent(),
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt);
  static Insertable<UserPreferenceRow> custom({
    Expression<String>? id,
    Expression<String>? value,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserPreferencesCompanion copyWith({
    Value<String>? id,
    Value<String?>? value,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? rowid,
  }) {
    return UserPreferencesCompanion(
      id: id ?? this.id,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserPreferencesCompanion(')
          ..write('id: $id, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserJournalEntriesTable extends UserJournalEntries
    with TableInfo<$UserJournalEntriesTable, UserJournalEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserJournalEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _observedAtMsMeta = const VerificationMeta(
    'observedAtMs',
  );
  @override
  late final GeneratedColumn<int> observedAtMs = GeneratedColumn<int>(
    'observed_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _observingDateMeta = const VerificationMeta(
    'observingDate',
  );
  @override
  late final GeneratedColumn<String> observingDate = GeneratedColumn<String>(
    'observing_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetDesignationMeta = const VerificationMeta(
    'targetDesignation',
  );
  @override
  late final GeneratedColumn<String> targetDesignation =
      GeneratedColumn<String>(
        'target_designation',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _targetSecondaryDesignationMeta =
      const VerificationMeta('targetSecondaryDesignation');
  @override
  late final GeneratedColumn<String> targetSecondaryDesignation =
      GeneratedColumn<String>(
        'target_secondary_designation',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _targetEnglishNameMeta = const VerificationMeta(
    'targetEnglishName',
  );
  @override
  late final GeneratedColumn<String> targetEnglishName =
      GeneratedColumn<String>(
        'target_english_name',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _targetChineseNameMeta = const VerificationMeta(
    'targetChineseName',
  );
  @override
  late final GeneratedColumn<String> targetChineseName =
      GeneratedColumn<String>(
        'target_chinese_name',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _targetCategoryMeta = const VerificationMeta(
    'targetCategory',
  );
  @override
  late final GeneratedColumn<String> targetCategory = GeneratedColumn<String>(
    'target_category',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetDsoTypeMeta = const VerificationMeta(
    'targetDsoType',
  );
  @override
  late final GeneratedColumn<String> targetDsoType = GeneratedColumn<String>(
    'target_dso_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetMessierNumberMeta =
      const VerificationMeta('targetMessierNumber');
  @override
  late final GeneratedColumn<int> targetMessierNumber = GeneratedColumn<int>(
    'target_messier_number',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetCaldwellNumberMeta =
      const VerificationMeta('targetCaldwellNumber');
  @override
  late final GeneratedColumn<int> targetCaldwellNumber = GeneratedColumn<int>(
    'target_caldwell_number',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetSpectralTypeMeta =
      const VerificationMeta('targetSpectralType');
  @override
  late final GeneratedColumn<String> targetSpectralType =
      GeneratedColumn<String>(
        'target_spectral_type',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _observationKindMeta = const VerificationMeta(
    'observationKind',
  );
  @override
  late final GeneratedColumn<String> observationKind = GeneratedColumn<String>(
    'observation_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant<String>('night'),
  );
  static const VerificationMeta _siteIdMeta = const VerificationMeta('siteId');
  @override
  late final GeneratedColumn<String> siteId = GeneratedColumn<String>(
    'site_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _siteNameMeta = const VerificationMeta(
    'siteName',
  );
  @override
  late final GeneratedColumn<String> siteName = GeneratedColumn<String>(
    'site_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _siteLatitudeDegMeta = const VerificationMeta(
    'siteLatitudeDeg',
  );
  @override
  late final GeneratedColumn<double> siteLatitudeDeg = GeneratedColumn<double>(
    'site_latitude_deg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _siteLongitudeDegMeta = const VerificationMeta(
    'siteLongitudeDeg',
  );
  @override
  late final GeneratedColumn<double> siteLongitudeDeg = GeneratedColumn<double>(
    'site_longitude_deg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _siteElevationMMeta = const VerificationMeta(
    'siteElevationM',
  );
  @override
  late final GeneratedColumn<double> siteElevationM = GeneratedColumn<double>(
    'site_elevation_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _siteTimeZoneIdMeta = const VerificationMeta(
    'siteTimeZoneId',
  );
  @override
  late final GeneratedColumn<String> siteTimeZoneId = GeneratedColumn<String>(
    'site_time_zone_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _equipmentIdMeta = const VerificationMeta(
    'equipmentId',
  );
  @override
  late final GeneratedColumn<String> equipmentId = GeneratedColumn<String>(
    'equipment_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _equipmentNameMeta = const VerificationMeta(
    'equipmentName',
  );
  @override
  late final GeneratedColumn<String> equipmentName = GeneratedColumn<String>(
    'equipment_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _equipmentJsonMeta = const VerificationMeta(
    'equipmentJson',
  );
  @override
  late final GeneratedColumn<String> equipmentJson = GeneratedColumn<String>(
    'equipment_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _moonPhaseAngleDegMeta = const VerificationMeta(
    'moonPhaseAngleDeg',
  );
  @override
  late final GeneratedColumn<double> moonPhaseAngleDeg =
      GeneratedColumn<double>(
        'moon_phase_angle_deg',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _moonIlluminatedFractionMeta =
      const VerificationMeta('moonIlluminatedFraction');
  @override
  late final GeneratedColumn<double> moonIlluminatedFraction =
      GeneratedColumn<double>(
        'moon_illuminated_fraction',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _moonIsWaxingMeta = const VerificationMeta(
    'moonIsWaxing',
  );
  @override
  late final GeneratedColumn<bool> moonIsWaxing = GeneratedColumn<bool>(
    'moon_is_waxing',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("moon_is_waxing" IN (0, 1))',
    ),
  );
  static const VerificationMeta _moonIsUpMeta = const VerificationMeta(
    'moonIsUp',
  );
  @override
  late final GeneratedColumn<bool> moonIsUp = GeneratedColumn<bool>(
    'moon_is_up',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("moon_is_up" IN (0, 1))',
    ),
  );
  static const VerificationMeta _moonAltitudeDegMeta = const VerificationMeta(
    'moonAltitudeDeg',
  );
  @override
  late final GeneratedColumn<double> moonAltitudeDeg = GeneratedColumn<double>(
    'moon_altitude_deg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _weatherJsonMeta = const VerificationMeta(
    'weatherJson',
  );
  @override
  late final GeneratedColumn<String> weatherJson = GeneratedColumn<String>(
    'weather_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _seeingRatingMeta = const VerificationMeta(
    'seeingRating',
  );
  @override
  late final GeneratedColumn<int> seeingRating = GeneratedColumn<int>(
    'seeing_rating',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _transparencyRatingMeta =
      const VerificationMeta('transparencyRating');
  @override
  late final GeneratedColumn<int> transparencyRating = GeneratedColumn<int>(
    'transparency_rating',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _skyMpsasMeta = const VerificationMeta(
    'skyMpsas',
  );
  @override
  late final GeneratedColumn<double> skyMpsas = GeneratedColumn<double>(
    'sky_mpsas',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant<String>(''),
  );
  static const VerificationMeta _attachmentsJsonMeta = const VerificationMeta(
    'attachmentsJson',
  );
  @override
  late final GeneratedColumn<String> attachmentsJson = GeneratedColumn<String>(
    'attachments_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant<String>('[]'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    observedAtMs,
    observingDate,
    targetId,
    targetDesignation,
    targetSecondaryDesignation,
    targetEnglishName,
    targetChineseName,
    targetCategory,
    targetDsoType,
    targetMessierNumber,
    targetCaldwellNumber,
    targetSpectralType,
    observationKind,
    siteId,
    siteName,
    siteLatitudeDeg,
    siteLongitudeDeg,
    siteElevationM,
    siteTimeZoneId,
    equipmentId,
    equipmentName,
    equipmentJson,
    moonPhaseAngleDeg,
    moonIlluminatedFraction,
    moonIsWaxing,
    moonIsUp,
    moonAltitudeDeg,
    weatherJson,
    seeingRating,
    transparencyRating,
    skyMpsas,
    notes,
    attachmentsJson,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_journal_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserJournalEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('observed_at_ms')) {
      context.handle(
        _observedAtMsMeta,
        observedAtMs.isAcceptableOrUnknown(
          data['observed_at_ms']!,
          _observedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_observedAtMsMeta);
    }
    if (data.containsKey('observing_date')) {
      context.handle(
        _observingDateMeta,
        observingDate.isAcceptableOrUnknown(
          data['observing_date']!,
          _observingDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_observingDateMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    if (data.containsKey('target_designation')) {
      context.handle(
        _targetDesignationMeta,
        targetDesignation.isAcceptableOrUnknown(
          data['target_designation']!,
          _targetDesignationMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetDesignationMeta);
    }
    if (data.containsKey('target_secondary_designation')) {
      context.handle(
        _targetSecondaryDesignationMeta,
        targetSecondaryDesignation.isAcceptableOrUnknown(
          data['target_secondary_designation']!,
          _targetSecondaryDesignationMeta,
        ),
      );
    }
    if (data.containsKey('target_english_name')) {
      context.handle(
        _targetEnglishNameMeta,
        targetEnglishName.isAcceptableOrUnknown(
          data['target_english_name']!,
          _targetEnglishNameMeta,
        ),
      );
    }
    if (data.containsKey('target_chinese_name')) {
      context.handle(
        _targetChineseNameMeta,
        targetChineseName.isAcceptableOrUnknown(
          data['target_chinese_name']!,
          _targetChineseNameMeta,
        ),
      );
    }
    if (data.containsKey('target_category')) {
      context.handle(
        _targetCategoryMeta,
        targetCategory.isAcceptableOrUnknown(
          data['target_category']!,
          _targetCategoryMeta,
        ),
      );
    }
    if (data.containsKey('target_dso_type')) {
      context.handle(
        _targetDsoTypeMeta,
        targetDsoType.isAcceptableOrUnknown(
          data['target_dso_type']!,
          _targetDsoTypeMeta,
        ),
      );
    }
    if (data.containsKey('target_messier_number')) {
      context.handle(
        _targetMessierNumberMeta,
        targetMessierNumber.isAcceptableOrUnknown(
          data['target_messier_number']!,
          _targetMessierNumberMeta,
        ),
      );
    }
    if (data.containsKey('target_caldwell_number')) {
      context.handle(
        _targetCaldwellNumberMeta,
        targetCaldwellNumber.isAcceptableOrUnknown(
          data['target_caldwell_number']!,
          _targetCaldwellNumberMeta,
        ),
      );
    }
    if (data.containsKey('target_spectral_type')) {
      context.handle(
        _targetSpectralTypeMeta,
        targetSpectralType.isAcceptableOrUnknown(
          data['target_spectral_type']!,
          _targetSpectralTypeMeta,
        ),
      );
    }
    if (data.containsKey('observation_kind')) {
      context.handle(
        _observationKindMeta,
        observationKind.isAcceptableOrUnknown(
          data['observation_kind']!,
          _observationKindMeta,
        ),
      );
    }
    if (data.containsKey('site_id')) {
      context.handle(
        _siteIdMeta,
        siteId.isAcceptableOrUnknown(data['site_id']!, _siteIdMeta),
      );
    }
    if (data.containsKey('site_name')) {
      context.handle(
        _siteNameMeta,
        siteName.isAcceptableOrUnknown(data['site_name']!, _siteNameMeta),
      );
    } else if (isInserting) {
      context.missing(_siteNameMeta);
    }
    if (data.containsKey('site_latitude_deg')) {
      context.handle(
        _siteLatitudeDegMeta,
        siteLatitudeDeg.isAcceptableOrUnknown(
          data['site_latitude_deg']!,
          _siteLatitudeDegMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_siteLatitudeDegMeta);
    }
    if (data.containsKey('site_longitude_deg')) {
      context.handle(
        _siteLongitudeDegMeta,
        siteLongitudeDeg.isAcceptableOrUnknown(
          data['site_longitude_deg']!,
          _siteLongitudeDegMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_siteLongitudeDegMeta);
    }
    if (data.containsKey('site_elevation_m')) {
      context.handle(
        _siteElevationMMeta,
        siteElevationM.isAcceptableOrUnknown(
          data['site_elevation_m']!,
          _siteElevationMMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_siteElevationMMeta);
    }
    if (data.containsKey('site_time_zone_id')) {
      context.handle(
        _siteTimeZoneIdMeta,
        siteTimeZoneId.isAcceptableOrUnknown(
          data['site_time_zone_id']!,
          _siteTimeZoneIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_siteTimeZoneIdMeta);
    }
    if (data.containsKey('equipment_id')) {
      context.handle(
        _equipmentIdMeta,
        equipmentId.isAcceptableOrUnknown(
          data['equipment_id']!,
          _equipmentIdMeta,
        ),
      );
    }
    if (data.containsKey('equipment_name')) {
      context.handle(
        _equipmentNameMeta,
        equipmentName.isAcceptableOrUnknown(
          data['equipment_name']!,
          _equipmentNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_equipmentNameMeta);
    }
    if (data.containsKey('equipment_json')) {
      context.handle(
        _equipmentJsonMeta,
        equipmentJson.isAcceptableOrUnknown(
          data['equipment_json']!,
          _equipmentJsonMeta,
        ),
      );
    }
    if (data.containsKey('moon_phase_angle_deg')) {
      context.handle(
        _moonPhaseAngleDegMeta,
        moonPhaseAngleDeg.isAcceptableOrUnknown(
          data['moon_phase_angle_deg']!,
          _moonPhaseAngleDegMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_moonPhaseAngleDegMeta);
    }
    if (data.containsKey('moon_illuminated_fraction')) {
      context.handle(
        _moonIlluminatedFractionMeta,
        moonIlluminatedFraction.isAcceptableOrUnknown(
          data['moon_illuminated_fraction']!,
          _moonIlluminatedFractionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_moonIlluminatedFractionMeta);
    }
    if (data.containsKey('moon_is_waxing')) {
      context.handle(
        _moonIsWaxingMeta,
        moonIsWaxing.isAcceptableOrUnknown(
          data['moon_is_waxing']!,
          _moonIsWaxingMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_moonIsWaxingMeta);
    }
    if (data.containsKey('moon_is_up')) {
      context.handle(
        _moonIsUpMeta,
        moonIsUp.isAcceptableOrUnknown(data['moon_is_up']!, _moonIsUpMeta),
      );
    }
    if (data.containsKey('moon_altitude_deg')) {
      context.handle(
        _moonAltitudeDegMeta,
        moonAltitudeDeg.isAcceptableOrUnknown(
          data['moon_altitude_deg']!,
          _moonAltitudeDegMeta,
        ),
      );
    }
    if (data.containsKey('weather_json')) {
      context.handle(
        _weatherJsonMeta,
        weatherJson.isAcceptableOrUnknown(
          data['weather_json']!,
          _weatherJsonMeta,
        ),
      );
    }
    if (data.containsKey('seeing_rating')) {
      context.handle(
        _seeingRatingMeta,
        seeingRating.isAcceptableOrUnknown(
          data['seeing_rating']!,
          _seeingRatingMeta,
        ),
      );
    }
    if (data.containsKey('transparency_rating')) {
      context.handle(
        _transparencyRatingMeta,
        transparencyRating.isAcceptableOrUnknown(
          data['transparency_rating']!,
          _transparencyRatingMeta,
        ),
      );
    }
    if (data.containsKey('sky_mpsas')) {
      context.handle(
        _skyMpsasMeta,
        skyMpsas.isAcceptableOrUnknown(data['sky_mpsas']!, _skyMpsasMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('attachments_json')) {
      context.handle(
        _attachmentsJsonMeta,
        attachmentsJson.isAcceptableOrUnknown(
          data['attachments_json']!,
          _attachmentsJsonMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserJournalEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserJournalEntryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      observedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}observed_at_ms'],
      )!,
      observingDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observing_date'],
      )!,
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      )!,
      targetDesignation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_designation'],
      )!,
      targetSecondaryDesignation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_secondary_designation'],
      ),
      targetEnglishName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_english_name'],
      ),
      targetChineseName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_chinese_name'],
      ),
      targetCategory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_category'],
      ),
      targetDsoType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_dso_type'],
      ),
      targetMessierNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_messier_number'],
      ),
      targetCaldwellNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_caldwell_number'],
      ),
      targetSpectralType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_spectral_type'],
      ),
      observationKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observation_kind'],
      )!,
      siteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}site_id'],
      ),
      siteName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}site_name'],
      )!,
      siteLatitudeDeg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}site_latitude_deg'],
      )!,
      siteLongitudeDeg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}site_longitude_deg'],
      )!,
      siteElevationM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}site_elevation_m'],
      )!,
      siteTimeZoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}site_time_zone_id'],
      )!,
      equipmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}equipment_id'],
      ),
      equipmentName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}equipment_name'],
      )!,
      equipmentJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}equipment_json'],
      ),
      moonPhaseAngleDeg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}moon_phase_angle_deg'],
      )!,
      moonIlluminatedFraction: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}moon_illuminated_fraction'],
      )!,
      moonIsWaxing: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}moon_is_waxing'],
      )!,
      moonIsUp: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}moon_is_up'],
      ),
      moonAltitudeDeg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}moon_altitude_deg'],
      ),
      weatherJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}weather_json'],
      ),
      seeingRating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seeing_rating'],
      ),
      transparencyRating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}transparency_rating'],
      ),
      skyMpsas: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sky_mpsas'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      attachmentsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachments_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $UserJournalEntriesTable createAlias(String alias) {
    return $UserJournalEntriesTable(attachedDatabase, alias);
  }
}

class UserJournalEntryRow extends DataClass
    implements Insertable<UserJournalEntryRow> {
  final String id;

  /// Exact observation timestamp in UTC epoch milliseconds.
  final int observedAtMs;

  /// Local observing evening date (`YYYY-MM-DD`, using the 06:00 local cutoff).
  final String observingDate;

  /// Target identity & metadata.
  final String targetId;
  final String targetDesignation;
  final String? targetSecondaryDesignation;
  final String? targetEnglishName;
  final String? targetChineseName;
  final String? targetCategory;
  final String? targetDsoType;
  final int? targetMessierNumber;
  final int? targetCaldwellNumber;
  final String? targetSpectralType;
  final String observationKind;

  /// Site reference & snapshot.
  final String? siteId;
  final String siteName;
  final double siteLatitudeDeg;
  final double siteLongitudeDeg;
  final double siteElevationM;
  final String siteTimeZoneId;

  /// Equipment reference & snapshot.
  final String? equipmentId;
  final String equipmentName;
  final String? equipmentJson;

  /// Moon snapshot.
  final double moonPhaseAngleDeg;
  final double moonIlluminatedFraction;
  final bool moonIsWaxing;
  final bool? moonIsUp;
  final double? moonAltitudeDeg;

  /// Optional weather snapshot JSON.
  final String? weatherJson;

  /// Observer ratings, sky brightness, and notes.
  final int? seeingRating;
  final int? transparencyRating;
  final double? skyMpsas;
  final String notes;

  /// JSON array of [JournalAttachment] (local paths only).
  final String attachmentsJson;

  /// Last modification timestamp in UTC epoch milliseconds.
  final int updatedAt;

  /// Soft-delete tombstone in UTC epoch milliseconds; null while active.
  final int? deletedAt;
  const UserJournalEntryRow({
    required this.id,
    required this.observedAtMs,
    required this.observingDate,
    required this.targetId,
    required this.targetDesignation,
    this.targetSecondaryDesignation,
    this.targetEnglishName,
    this.targetChineseName,
    this.targetCategory,
    this.targetDsoType,
    this.targetMessierNumber,
    this.targetCaldwellNumber,
    this.targetSpectralType,
    required this.observationKind,
    this.siteId,
    required this.siteName,
    required this.siteLatitudeDeg,
    required this.siteLongitudeDeg,
    required this.siteElevationM,
    required this.siteTimeZoneId,
    this.equipmentId,
    required this.equipmentName,
    this.equipmentJson,
    required this.moonPhaseAngleDeg,
    required this.moonIlluminatedFraction,
    required this.moonIsWaxing,
    this.moonIsUp,
    this.moonAltitudeDeg,
    this.weatherJson,
    this.seeingRating,
    this.transparencyRating,
    this.skyMpsas,
    required this.notes,
    required this.attachmentsJson,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['observed_at_ms'] = Variable<int>(observedAtMs);
    map['observing_date'] = Variable<String>(observingDate);
    map['target_id'] = Variable<String>(targetId);
    map['target_designation'] = Variable<String>(targetDesignation);
    if (!nullToAbsent || targetSecondaryDesignation != null) {
      map['target_secondary_designation'] = Variable<String>(
        targetSecondaryDesignation,
      );
    }
    if (!nullToAbsent || targetEnglishName != null) {
      map['target_english_name'] = Variable<String>(targetEnglishName);
    }
    if (!nullToAbsent || targetChineseName != null) {
      map['target_chinese_name'] = Variable<String>(targetChineseName);
    }
    if (!nullToAbsent || targetCategory != null) {
      map['target_category'] = Variable<String>(targetCategory);
    }
    if (!nullToAbsent || targetDsoType != null) {
      map['target_dso_type'] = Variable<String>(targetDsoType);
    }
    if (!nullToAbsent || targetMessierNumber != null) {
      map['target_messier_number'] = Variable<int>(targetMessierNumber);
    }
    if (!nullToAbsent || targetCaldwellNumber != null) {
      map['target_caldwell_number'] = Variable<int>(targetCaldwellNumber);
    }
    if (!nullToAbsent || targetSpectralType != null) {
      map['target_spectral_type'] = Variable<String>(targetSpectralType);
    }
    map['observation_kind'] = Variable<String>(observationKind);
    if (!nullToAbsent || siteId != null) {
      map['site_id'] = Variable<String>(siteId);
    }
    map['site_name'] = Variable<String>(siteName);
    map['site_latitude_deg'] = Variable<double>(siteLatitudeDeg);
    map['site_longitude_deg'] = Variable<double>(siteLongitudeDeg);
    map['site_elevation_m'] = Variable<double>(siteElevationM);
    map['site_time_zone_id'] = Variable<String>(siteTimeZoneId);
    if (!nullToAbsent || equipmentId != null) {
      map['equipment_id'] = Variable<String>(equipmentId);
    }
    map['equipment_name'] = Variable<String>(equipmentName);
    if (!nullToAbsent || equipmentJson != null) {
      map['equipment_json'] = Variable<String>(equipmentJson);
    }
    map['moon_phase_angle_deg'] = Variable<double>(moonPhaseAngleDeg);
    map['moon_illuminated_fraction'] = Variable<double>(
      moonIlluminatedFraction,
    );
    map['moon_is_waxing'] = Variable<bool>(moonIsWaxing);
    if (!nullToAbsent || moonIsUp != null) {
      map['moon_is_up'] = Variable<bool>(moonIsUp);
    }
    if (!nullToAbsent || moonAltitudeDeg != null) {
      map['moon_altitude_deg'] = Variable<double>(moonAltitudeDeg);
    }
    if (!nullToAbsent || weatherJson != null) {
      map['weather_json'] = Variable<String>(weatherJson);
    }
    if (!nullToAbsent || seeingRating != null) {
      map['seeing_rating'] = Variable<int>(seeingRating);
    }
    if (!nullToAbsent || transparencyRating != null) {
      map['transparency_rating'] = Variable<int>(transparencyRating);
    }
    if (!nullToAbsent || skyMpsas != null) {
      map['sky_mpsas'] = Variable<double>(skyMpsas);
    }
    map['notes'] = Variable<String>(notes);
    map['attachments_json'] = Variable<String>(attachmentsJson);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    return map;
  }

  UserJournalEntriesCompanion toCompanion(bool nullToAbsent) {
    return UserJournalEntriesCompanion(
      id: Value(id),
      observedAtMs: Value(observedAtMs),
      observingDate: Value(observingDate),
      targetId: Value(targetId),
      targetDesignation: Value(targetDesignation),
      targetSecondaryDesignation:
          targetSecondaryDesignation == null && nullToAbsent
          ? const Value.absent()
          : Value(targetSecondaryDesignation),
      targetEnglishName: targetEnglishName == null && nullToAbsent
          ? const Value.absent()
          : Value(targetEnglishName),
      targetChineseName: targetChineseName == null && nullToAbsent
          ? const Value.absent()
          : Value(targetChineseName),
      targetCategory: targetCategory == null && nullToAbsent
          ? const Value.absent()
          : Value(targetCategory),
      targetDsoType: targetDsoType == null && nullToAbsent
          ? const Value.absent()
          : Value(targetDsoType),
      targetMessierNumber: targetMessierNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(targetMessierNumber),
      targetCaldwellNumber: targetCaldwellNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(targetCaldwellNumber),
      targetSpectralType: targetSpectralType == null && nullToAbsent
          ? const Value.absent()
          : Value(targetSpectralType),
      observationKind: Value(observationKind),
      siteId: siteId == null && nullToAbsent
          ? const Value.absent()
          : Value(siteId),
      siteName: Value(siteName),
      siteLatitudeDeg: Value(siteLatitudeDeg),
      siteLongitudeDeg: Value(siteLongitudeDeg),
      siteElevationM: Value(siteElevationM),
      siteTimeZoneId: Value(siteTimeZoneId),
      equipmentId: equipmentId == null && nullToAbsent
          ? const Value.absent()
          : Value(equipmentId),
      equipmentName: Value(equipmentName),
      equipmentJson: equipmentJson == null && nullToAbsent
          ? const Value.absent()
          : Value(equipmentJson),
      moonPhaseAngleDeg: Value(moonPhaseAngleDeg),
      moonIlluminatedFraction: Value(moonIlluminatedFraction),
      moonIsWaxing: Value(moonIsWaxing),
      moonIsUp: moonIsUp == null && nullToAbsent
          ? const Value.absent()
          : Value(moonIsUp),
      moonAltitudeDeg: moonAltitudeDeg == null && nullToAbsent
          ? const Value.absent()
          : Value(moonAltitudeDeg),
      weatherJson: weatherJson == null && nullToAbsent
          ? const Value.absent()
          : Value(weatherJson),
      seeingRating: seeingRating == null && nullToAbsent
          ? const Value.absent()
          : Value(seeingRating),
      transparencyRating: transparencyRating == null && nullToAbsent
          ? const Value.absent()
          : Value(transparencyRating),
      skyMpsas: skyMpsas == null && nullToAbsent
          ? const Value.absent()
          : Value(skyMpsas),
      notes: Value(notes),
      attachmentsJson: Value(attachmentsJson),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory UserJournalEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserJournalEntryRow(
      id: serializer.fromJson<String>(json['id']),
      observedAtMs: serializer.fromJson<int>(json['observedAtMs']),
      observingDate: serializer.fromJson<String>(json['observingDate']),
      targetId: serializer.fromJson<String>(json['targetId']),
      targetDesignation: serializer.fromJson<String>(json['targetDesignation']),
      targetSecondaryDesignation: serializer.fromJson<String?>(
        json['targetSecondaryDesignation'],
      ),
      targetEnglishName: serializer.fromJson<String?>(
        json['targetEnglishName'],
      ),
      targetChineseName: serializer.fromJson<String?>(
        json['targetChineseName'],
      ),
      targetCategory: serializer.fromJson<String?>(json['targetCategory']),
      targetDsoType: serializer.fromJson<String?>(json['targetDsoType']),
      targetMessierNumber: serializer.fromJson<int?>(
        json['targetMessierNumber'],
      ),
      targetCaldwellNumber: serializer.fromJson<int?>(
        json['targetCaldwellNumber'],
      ),
      targetSpectralType: serializer.fromJson<String?>(
        json['targetSpectralType'],
      ),
      observationKind: serializer.fromJson<String>(json['observationKind']),
      siteId: serializer.fromJson<String?>(json['siteId']),
      siteName: serializer.fromJson<String>(json['siteName']),
      siteLatitudeDeg: serializer.fromJson<double>(json['siteLatitudeDeg']),
      siteLongitudeDeg: serializer.fromJson<double>(json['siteLongitudeDeg']),
      siteElevationM: serializer.fromJson<double>(json['siteElevationM']),
      siteTimeZoneId: serializer.fromJson<String>(json['siteTimeZoneId']),
      equipmentId: serializer.fromJson<String?>(json['equipmentId']),
      equipmentName: serializer.fromJson<String>(json['equipmentName']),
      equipmentJson: serializer.fromJson<String?>(json['equipmentJson']),
      moonPhaseAngleDeg: serializer.fromJson<double>(json['moonPhaseAngleDeg']),
      moonIlluminatedFraction: serializer.fromJson<double>(
        json['moonIlluminatedFraction'],
      ),
      moonIsWaxing: serializer.fromJson<bool>(json['moonIsWaxing']),
      moonIsUp: serializer.fromJson<bool?>(json['moonIsUp']),
      moonAltitudeDeg: serializer.fromJson<double?>(json['moonAltitudeDeg']),
      weatherJson: serializer.fromJson<String?>(json['weatherJson']),
      seeingRating: serializer.fromJson<int?>(json['seeingRating']),
      transparencyRating: serializer.fromJson<int?>(json['transparencyRating']),
      skyMpsas: serializer.fromJson<double?>(json['skyMpsas']),
      notes: serializer.fromJson<String>(json['notes']),
      attachmentsJson: serializer.fromJson<String>(json['attachmentsJson']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'observedAtMs': serializer.toJson<int>(observedAtMs),
      'observingDate': serializer.toJson<String>(observingDate),
      'targetId': serializer.toJson<String>(targetId),
      'targetDesignation': serializer.toJson<String>(targetDesignation),
      'targetSecondaryDesignation': serializer.toJson<String?>(
        targetSecondaryDesignation,
      ),
      'targetEnglishName': serializer.toJson<String?>(targetEnglishName),
      'targetChineseName': serializer.toJson<String?>(targetChineseName),
      'targetCategory': serializer.toJson<String?>(targetCategory),
      'targetDsoType': serializer.toJson<String?>(targetDsoType),
      'targetMessierNumber': serializer.toJson<int?>(targetMessierNumber),
      'targetCaldwellNumber': serializer.toJson<int?>(targetCaldwellNumber),
      'targetSpectralType': serializer.toJson<String?>(targetSpectralType),
      'observationKind': serializer.toJson<String>(observationKind),
      'siteId': serializer.toJson<String?>(siteId),
      'siteName': serializer.toJson<String>(siteName),
      'siteLatitudeDeg': serializer.toJson<double>(siteLatitudeDeg),
      'siteLongitudeDeg': serializer.toJson<double>(siteLongitudeDeg),
      'siteElevationM': serializer.toJson<double>(siteElevationM),
      'siteTimeZoneId': serializer.toJson<String>(siteTimeZoneId),
      'equipmentId': serializer.toJson<String?>(equipmentId),
      'equipmentName': serializer.toJson<String>(equipmentName),
      'equipmentJson': serializer.toJson<String?>(equipmentJson),
      'moonPhaseAngleDeg': serializer.toJson<double>(moonPhaseAngleDeg),
      'moonIlluminatedFraction': serializer.toJson<double>(
        moonIlluminatedFraction,
      ),
      'moonIsWaxing': serializer.toJson<bool>(moonIsWaxing),
      'moonIsUp': serializer.toJson<bool?>(moonIsUp),
      'moonAltitudeDeg': serializer.toJson<double?>(moonAltitudeDeg),
      'weatherJson': serializer.toJson<String?>(weatherJson),
      'seeingRating': serializer.toJson<int?>(seeingRating),
      'transparencyRating': serializer.toJson<int?>(transparencyRating),
      'skyMpsas': serializer.toJson<double?>(skyMpsas),
      'notes': serializer.toJson<String>(notes),
      'attachmentsJson': serializer.toJson<String>(attachmentsJson),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
    };
  }

  UserJournalEntryRow copyWith({
    String? id,
    int? observedAtMs,
    String? observingDate,
    String? targetId,
    String? targetDesignation,
    Value<String?> targetSecondaryDesignation = const Value.absent(),
    Value<String?> targetEnglishName = const Value.absent(),
    Value<String?> targetChineseName = const Value.absent(),
    Value<String?> targetCategory = const Value.absent(),
    Value<String?> targetDsoType = const Value.absent(),
    Value<int?> targetMessierNumber = const Value.absent(),
    Value<int?> targetCaldwellNumber = const Value.absent(),
    Value<String?> targetSpectralType = const Value.absent(),
    String? observationKind,
    Value<String?> siteId = const Value.absent(),
    String? siteName,
    double? siteLatitudeDeg,
    double? siteLongitudeDeg,
    double? siteElevationM,
    String? siteTimeZoneId,
    Value<String?> equipmentId = const Value.absent(),
    String? equipmentName,
    Value<String?> equipmentJson = const Value.absent(),
    double? moonPhaseAngleDeg,
    double? moonIlluminatedFraction,
    bool? moonIsWaxing,
    Value<bool?> moonIsUp = const Value.absent(),
    Value<double?> moonAltitudeDeg = const Value.absent(),
    Value<String?> weatherJson = const Value.absent(),
    Value<int?> seeingRating = const Value.absent(),
    Value<int?> transparencyRating = const Value.absent(),
    Value<double?> skyMpsas = const Value.absent(),
    String? notes,
    String? attachmentsJson,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
  }) => UserJournalEntryRow(
    id: id ?? this.id,
    observedAtMs: observedAtMs ?? this.observedAtMs,
    observingDate: observingDate ?? this.observingDate,
    targetId: targetId ?? this.targetId,
    targetDesignation: targetDesignation ?? this.targetDesignation,
    targetSecondaryDesignation: targetSecondaryDesignation.present
        ? targetSecondaryDesignation.value
        : this.targetSecondaryDesignation,
    targetEnglishName: targetEnglishName.present
        ? targetEnglishName.value
        : this.targetEnglishName,
    targetChineseName: targetChineseName.present
        ? targetChineseName.value
        : this.targetChineseName,
    targetCategory: targetCategory.present
        ? targetCategory.value
        : this.targetCategory,
    targetDsoType: targetDsoType.present
        ? targetDsoType.value
        : this.targetDsoType,
    targetMessierNumber: targetMessierNumber.present
        ? targetMessierNumber.value
        : this.targetMessierNumber,
    targetCaldwellNumber: targetCaldwellNumber.present
        ? targetCaldwellNumber.value
        : this.targetCaldwellNumber,
    targetSpectralType: targetSpectralType.present
        ? targetSpectralType.value
        : this.targetSpectralType,
    observationKind: observationKind ?? this.observationKind,
    siteId: siteId.present ? siteId.value : this.siteId,
    siteName: siteName ?? this.siteName,
    siteLatitudeDeg: siteLatitudeDeg ?? this.siteLatitudeDeg,
    siteLongitudeDeg: siteLongitudeDeg ?? this.siteLongitudeDeg,
    siteElevationM: siteElevationM ?? this.siteElevationM,
    siteTimeZoneId: siteTimeZoneId ?? this.siteTimeZoneId,
    equipmentId: equipmentId.present ? equipmentId.value : this.equipmentId,
    equipmentName: equipmentName ?? this.equipmentName,
    equipmentJson: equipmentJson.present
        ? equipmentJson.value
        : this.equipmentJson,
    moonPhaseAngleDeg: moonPhaseAngleDeg ?? this.moonPhaseAngleDeg,
    moonIlluminatedFraction:
        moonIlluminatedFraction ?? this.moonIlluminatedFraction,
    moonIsWaxing: moonIsWaxing ?? this.moonIsWaxing,
    moonIsUp: moonIsUp.present ? moonIsUp.value : this.moonIsUp,
    moonAltitudeDeg: moonAltitudeDeg.present
        ? moonAltitudeDeg.value
        : this.moonAltitudeDeg,
    weatherJson: weatherJson.present ? weatherJson.value : this.weatherJson,
    seeingRating: seeingRating.present ? seeingRating.value : this.seeingRating,
    transparencyRating: transparencyRating.present
        ? transparencyRating.value
        : this.transparencyRating,
    skyMpsas: skyMpsas.present ? skyMpsas.value : this.skyMpsas,
    notes: notes ?? this.notes,
    attachmentsJson: attachmentsJson ?? this.attachmentsJson,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  UserJournalEntryRow copyWithCompanion(UserJournalEntriesCompanion data) {
    return UserJournalEntryRow(
      id: data.id.present ? data.id.value : this.id,
      observedAtMs: data.observedAtMs.present
          ? data.observedAtMs.value
          : this.observedAtMs,
      observingDate: data.observingDate.present
          ? data.observingDate.value
          : this.observingDate,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      targetDesignation: data.targetDesignation.present
          ? data.targetDesignation.value
          : this.targetDesignation,
      targetSecondaryDesignation: data.targetSecondaryDesignation.present
          ? data.targetSecondaryDesignation.value
          : this.targetSecondaryDesignation,
      targetEnglishName: data.targetEnglishName.present
          ? data.targetEnglishName.value
          : this.targetEnglishName,
      targetChineseName: data.targetChineseName.present
          ? data.targetChineseName.value
          : this.targetChineseName,
      targetCategory: data.targetCategory.present
          ? data.targetCategory.value
          : this.targetCategory,
      targetDsoType: data.targetDsoType.present
          ? data.targetDsoType.value
          : this.targetDsoType,
      targetMessierNumber: data.targetMessierNumber.present
          ? data.targetMessierNumber.value
          : this.targetMessierNumber,
      targetCaldwellNumber: data.targetCaldwellNumber.present
          ? data.targetCaldwellNumber.value
          : this.targetCaldwellNumber,
      targetSpectralType: data.targetSpectralType.present
          ? data.targetSpectralType.value
          : this.targetSpectralType,
      observationKind: data.observationKind.present
          ? data.observationKind.value
          : this.observationKind,
      siteId: data.siteId.present ? data.siteId.value : this.siteId,
      siteName: data.siteName.present ? data.siteName.value : this.siteName,
      siteLatitudeDeg: data.siteLatitudeDeg.present
          ? data.siteLatitudeDeg.value
          : this.siteLatitudeDeg,
      siteLongitudeDeg: data.siteLongitudeDeg.present
          ? data.siteLongitudeDeg.value
          : this.siteLongitudeDeg,
      siteElevationM: data.siteElevationM.present
          ? data.siteElevationM.value
          : this.siteElevationM,
      siteTimeZoneId: data.siteTimeZoneId.present
          ? data.siteTimeZoneId.value
          : this.siteTimeZoneId,
      equipmentId: data.equipmentId.present
          ? data.equipmentId.value
          : this.equipmentId,
      equipmentName: data.equipmentName.present
          ? data.equipmentName.value
          : this.equipmentName,
      equipmentJson: data.equipmentJson.present
          ? data.equipmentJson.value
          : this.equipmentJson,
      moonPhaseAngleDeg: data.moonPhaseAngleDeg.present
          ? data.moonPhaseAngleDeg.value
          : this.moonPhaseAngleDeg,
      moonIlluminatedFraction: data.moonIlluminatedFraction.present
          ? data.moonIlluminatedFraction.value
          : this.moonIlluminatedFraction,
      moonIsWaxing: data.moonIsWaxing.present
          ? data.moonIsWaxing.value
          : this.moonIsWaxing,
      moonIsUp: data.moonIsUp.present ? data.moonIsUp.value : this.moonIsUp,
      moonAltitudeDeg: data.moonAltitudeDeg.present
          ? data.moonAltitudeDeg.value
          : this.moonAltitudeDeg,
      weatherJson: data.weatherJson.present
          ? data.weatherJson.value
          : this.weatherJson,
      seeingRating: data.seeingRating.present
          ? data.seeingRating.value
          : this.seeingRating,
      transparencyRating: data.transparencyRating.present
          ? data.transparencyRating.value
          : this.transparencyRating,
      skyMpsas: data.skyMpsas.present ? data.skyMpsas.value : this.skyMpsas,
      notes: data.notes.present ? data.notes.value : this.notes,
      attachmentsJson: data.attachmentsJson.present
          ? data.attachmentsJson.value
          : this.attachmentsJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserJournalEntryRow(')
          ..write('id: $id, ')
          ..write('observedAtMs: $observedAtMs, ')
          ..write('observingDate: $observingDate, ')
          ..write('targetId: $targetId, ')
          ..write('targetDesignation: $targetDesignation, ')
          ..write('targetSecondaryDesignation: $targetSecondaryDesignation, ')
          ..write('targetEnglishName: $targetEnglishName, ')
          ..write('targetChineseName: $targetChineseName, ')
          ..write('targetCategory: $targetCategory, ')
          ..write('targetDsoType: $targetDsoType, ')
          ..write('targetMessierNumber: $targetMessierNumber, ')
          ..write('targetCaldwellNumber: $targetCaldwellNumber, ')
          ..write('targetSpectralType: $targetSpectralType, ')
          ..write('observationKind: $observationKind, ')
          ..write('siteId: $siteId, ')
          ..write('siteName: $siteName, ')
          ..write('siteLatitudeDeg: $siteLatitudeDeg, ')
          ..write('siteLongitudeDeg: $siteLongitudeDeg, ')
          ..write('siteElevationM: $siteElevationM, ')
          ..write('siteTimeZoneId: $siteTimeZoneId, ')
          ..write('equipmentId: $equipmentId, ')
          ..write('equipmentName: $equipmentName, ')
          ..write('equipmentJson: $equipmentJson, ')
          ..write('moonPhaseAngleDeg: $moonPhaseAngleDeg, ')
          ..write('moonIlluminatedFraction: $moonIlluminatedFraction, ')
          ..write('moonIsWaxing: $moonIsWaxing, ')
          ..write('moonIsUp: $moonIsUp, ')
          ..write('moonAltitudeDeg: $moonAltitudeDeg, ')
          ..write('weatherJson: $weatherJson, ')
          ..write('seeingRating: $seeingRating, ')
          ..write('transparencyRating: $transparencyRating, ')
          ..write('skyMpsas: $skyMpsas, ')
          ..write('notes: $notes, ')
          ..write('attachmentsJson: $attachmentsJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    observedAtMs,
    observingDate,
    targetId,
    targetDesignation,
    targetSecondaryDesignation,
    targetEnglishName,
    targetChineseName,
    targetCategory,
    targetDsoType,
    targetMessierNumber,
    targetCaldwellNumber,
    targetSpectralType,
    observationKind,
    siteId,
    siteName,
    siteLatitudeDeg,
    siteLongitudeDeg,
    siteElevationM,
    siteTimeZoneId,
    equipmentId,
    equipmentName,
    equipmentJson,
    moonPhaseAngleDeg,
    moonIlluminatedFraction,
    moonIsWaxing,
    moonIsUp,
    moonAltitudeDeg,
    weatherJson,
    seeingRating,
    transparencyRating,
    skyMpsas,
    notes,
    attachmentsJson,
    updatedAt,
    deletedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserJournalEntryRow &&
          other.id == this.id &&
          other.observedAtMs == this.observedAtMs &&
          other.observingDate == this.observingDate &&
          other.targetId == this.targetId &&
          other.targetDesignation == this.targetDesignation &&
          other.targetSecondaryDesignation == this.targetSecondaryDesignation &&
          other.targetEnglishName == this.targetEnglishName &&
          other.targetChineseName == this.targetChineseName &&
          other.targetCategory == this.targetCategory &&
          other.targetDsoType == this.targetDsoType &&
          other.targetMessierNumber == this.targetMessierNumber &&
          other.targetCaldwellNumber == this.targetCaldwellNumber &&
          other.targetSpectralType == this.targetSpectralType &&
          other.observationKind == this.observationKind &&
          other.siteId == this.siteId &&
          other.siteName == this.siteName &&
          other.siteLatitudeDeg == this.siteLatitudeDeg &&
          other.siteLongitudeDeg == this.siteLongitudeDeg &&
          other.siteElevationM == this.siteElevationM &&
          other.siteTimeZoneId == this.siteTimeZoneId &&
          other.equipmentId == this.equipmentId &&
          other.equipmentName == this.equipmentName &&
          other.equipmentJson == this.equipmentJson &&
          other.moonPhaseAngleDeg == this.moonPhaseAngleDeg &&
          other.moonIlluminatedFraction == this.moonIlluminatedFraction &&
          other.moonIsWaxing == this.moonIsWaxing &&
          other.moonIsUp == this.moonIsUp &&
          other.moonAltitudeDeg == this.moonAltitudeDeg &&
          other.weatherJson == this.weatherJson &&
          other.seeingRating == this.seeingRating &&
          other.transparencyRating == this.transparencyRating &&
          other.skyMpsas == this.skyMpsas &&
          other.notes == this.notes &&
          other.attachmentsJson == this.attachmentsJson &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class UserJournalEntriesCompanion extends UpdateCompanion<UserJournalEntryRow> {
  final Value<String> id;
  final Value<int> observedAtMs;
  final Value<String> observingDate;
  final Value<String> targetId;
  final Value<String> targetDesignation;
  final Value<String?> targetSecondaryDesignation;
  final Value<String?> targetEnglishName;
  final Value<String?> targetChineseName;
  final Value<String?> targetCategory;
  final Value<String?> targetDsoType;
  final Value<int?> targetMessierNumber;
  final Value<int?> targetCaldwellNumber;
  final Value<String?> targetSpectralType;
  final Value<String> observationKind;
  final Value<String?> siteId;
  final Value<String> siteName;
  final Value<double> siteLatitudeDeg;
  final Value<double> siteLongitudeDeg;
  final Value<double> siteElevationM;
  final Value<String> siteTimeZoneId;
  final Value<String?> equipmentId;
  final Value<String> equipmentName;
  final Value<String?> equipmentJson;
  final Value<double> moonPhaseAngleDeg;
  final Value<double> moonIlluminatedFraction;
  final Value<bool> moonIsWaxing;
  final Value<bool?> moonIsUp;
  final Value<double?> moonAltitudeDeg;
  final Value<String?> weatherJson;
  final Value<int?> seeingRating;
  final Value<int?> transparencyRating;
  final Value<double?> skyMpsas;
  final Value<String> notes;
  final Value<String> attachmentsJson;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<int> rowid;
  const UserJournalEntriesCompanion({
    this.id = const Value.absent(),
    this.observedAtMs = const Value.absent(),
    this.observingDate = const Value.absent(),
    this.targetId = const Value.absent(),
    this.targetDesignation = const Value.absent(),
    this.targetSecondaryDesignation = const Value.absent(),
    this.targetEnglishName = const Value.absent(),
    this.targetChineseName = const Value.absent(),
    this.targetCategory = const Value.absent(),
    this.targetDsoType = const Value.absent(),
    this.targetMessierNumber = const Value.absent(),
    this.targetCaldwellNumber = const Value.absent(),
    this.targetSpectralType = const Value.absent(),
    this.observationKind = const Value.absent(),
    this.siteId = const Value.absent(),
    this.siteName = const Value.absent(),
    this.siteLatitudeDeg = const Value.absent(),
    this.siteLongitudeDeg = const Value.absent(),
    this.siteElevationM = const Value.absent(),
    this.siteTimeZoneId = const Value.absent(),
    this.equipmentId = const Value.absent(),
    this.equipmentName = const Value.absent(),
    this.equipmentJson = const Value.absent(),
    this.moonPhaseAngleDeg = const Value.absent(),
    this.moonIlluminatedFraction = const Value.absent(),
    this.moonIsWaxing = const Value.absent(),
    this.moonIsUp = const Value.absent(),
    this.moonAltitudeDeg = const Value.absent(),
    this.weatherJson = const Value.absent(),
    this.seeingRating = const Value.absent(),
    this.transparencyRating = const Value.absent(),
    this.skyMpsas = const Value.absent(),
    this.notes = const Value.absent(),
    this.attachmentsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserJournalEntriesCompanion.insert({
    required String id,
    required int observedAtMs,
    required String observingDate,
    required String targetId,
    required String targetDesignation,
    this.targetSecondaryDesignation = const Value.absent(),
    this.targetEnglishName = const Value.absent(),
    this.targetChineseName = const Value.absent(),
    this.targetCategory = const Value.absent(),
    this.targetDsoType = const Value.absent(),
    this.targetMessierNumber = const Value.absent(),
    this.targetCaldwellNumber = const Value.absent(),
    this.targetSpectralType = const Value.absent(),
    this.observationKind = const Value.absent(),
    this.siteId = const Value.absent(),
    required String siteName,
    required double siteLatitudeDeg,
    required double siteLongitudeDeg,
    required double siteElevationM,
    required String siteTimeZoneId,
    this.equipmentId = const Value.absent(),
    required String equipmentName,
    this.equipmentJson = const Value.absent(),
    required double moonPhaseAngleDeg,
    required double moonIlluminatedFraction,
    required bool moonIsWaxing,
    this.moonIsUp = const Value.absent(),
    this.moonAltitudeDeg = const Value.absent(),
    this.weatherJson = const Value.absent(),
    this.seeingRating = const Value.absent(),
    this.transparencyRating = const Value.absent(),
    this.skyMpsas = const Value.absent(),
    this.notes = const Value.absent(),
    this.attachmentsJson = const Value.absent(),
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       observedAtMs = Value(observedAtMs),
       observingDate = Value(observingDate),
       targetId = Value(targetId),
       targetDesignation = Value(targetDesignation),
       siteName = Value(siteName),
       siteLatitudeDeg = Value(siteLatitudeDeg),
       siteLongitudeDeg = Value(siteLongitudeDeg),
       siteElevationM = Value(siteElevationM),
       siteTimeZoneId = Value(siteTimeZoneId),
       equipmentName = Value(equipmentName),
       moonPhaseAngleDeg = Value(moonPhaseAngleDeg),
       moonIlluminatedFraction = Value(moonIlluminatedFraction),
       moonIsWaxing = Value(moonIsWaxing),
       updatedAt = Value(updatedAt);
  static Insertable<UserJournalEntryRow> custom({
    Expression<String>? id,
    Expression<int>? observedAtMs,
    Expression<String>? observingDate,
    Expression<String>? targetId,
    Expression<String>? targetDesignation,
    Expression<String>? targetSecondaryDesignation,
    Expression<String>? targetEnglishName,
    Expression<String>? targetChineseName,
    Expression<String>? targetCategory,
    Expression<String>? targetDsoType,
    Expression<int>? targetMessierNumber,
    Expression<int>? targetCaldwellNumber,
    Expression<String>? targetSpectralType,
    Expression<String>? observationKind,
    Expression<String>? siteId,
    Expression<String>? siteName,
    Expression<double>? siteLatitudeDeg,
    Expression<double>? siteLongitudeDeg,
    Expression<double>? siteElevationM,
    Expression<String>? siteTimeZoneId,
    Expression<String>? equipmentId,
    Expression<String>? equipmentName,
    Expression<String>? equipmentJson,
    Expression<double>? moonPhaseAngleDeg,
    Expression<double>? moonIlluminatedFraction,
    Expression<bool>? moonIsWaxing,
    Expression<bool>? moonIsUp,
    Expression<double>? moonAltitudeDeg,
    Expression<String>? weatherJson,
    Expression<int>? seeingRating,
    Expression<int>? transparencyRating,
    Expression<double>? skyMpsas,
    Expression<String>? notes,
    Expression<String>? attachmentsJson,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (observedAtMs != null) 'observed_at_ms': observedAtMs,
      if (observingDate != null) 'observing_date': observingDate,
      if (targetId != null) 'target_id': targetId,
      if (targetDesignation != null) 'target_designation': targetDesignation,
      if (targetSecondaryDesignation != null)
        'target_secondary_designation': targetSecondaryDesignation,
      if (targetEnglishName != null) 'target_english_name': targetEnglishName,
      if (targetChineseName != null) 'target_chinese_name': targetChineseName,
      if (targetCategory != null) 'target_category': targetCategory,
      if (targetDsoType != null) 'target_dso_type': targetDsoType,
      if (targetMessierNumber != null)
        'target_messier_number': targetMessierNumber,
      if (targetCaldwellNumber != null)
        'target_caldwell_number': targetCaldwellNumber,
      if (targetSpectralType != null)
        'target_spectral_type': targetSpectralType,
      if (observationKind != null) 'observation_kind': observationKind,
      if (siteId != null) 'site_id': siteId,
      if (siteName != null) 'site_name': siteName,
      if (siteLatitudeDeg != null) 'site_latitude_deg': siteLatitudeDeg,
      if (siteLongitudeDeg != null) 'site_longitude_deg': siteLongitudeDeg,
      if (siteElevationM != null) 'site_elevation_m': siteElevationM,
      if (siteTimeZoneId != null) 'site_time_zone_id': siteTimeZoneId,
      if (equipmentId != null) 'equipment_id': equipmentId,
      if (equipmentName != null) 'equipment_name': equipmentName,
      if (equipmentJson != null) 'equipment_json': equipmentJson,
      if (moonPhaseAngleDeg != null) 'moon_phase_angle_deg': moonPhaseAngleDeg,
      if (moonIlluminatedFraction != null)
        'moon_illuminated_fraction': moonIlluminatedFraction,
      if (moonIsWaxing != null) 'moon_is_waxing': moonIsWaxing,
      if (moonIsUp != null) 'moon_is_up': moonIsUp,
      if (moonAltitudeDeg != null) 'moon_altitude_deg': moonAltitudeDeg,
      if (weatherJson != null) 'weather_json': weatherJson,
      if (seeingRating != null) 'seeing_rating': seeingRating,
      if (transparencyRating != null) 'transparency_rating': transparencyRating,
      if (skyMpsas != null) 'sky_mpsas': skyMpsas,
      if (notes != null) 'notes': notes,
      if (attachmentsJson != null) 'attachments_json': attachmentsJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserJournalEntriesCompanion copyWith({
    Value<String>? id,
    Value<int>? observedAtMs,
    Value<String>? observingDate,
    Value<String>? targetId,
    Value<String>? targetDesignation,
    Value<String?>? targetSecondaryDesignation,
    Value<String?>? targetEnglishName,
    Value<String?>? targetChineseName,
    Value<String?>? targetCategory,
    Value<String?>? targetDsoType,
    Value<int?>? targetMessierNumber,
    Value<int?>? targetCaldwellNumber,
    Value<String?>? targetSpectralType,
    Value<String>? observationKind,
    Value<String?>? siteId,
    Value<String>? siteName,
    Value<double>? siteLatitudeDeg,
    Value<double>? siteLongitudeDeg,
    Value<double>? siteElevationM,
    Value<String>? siteTimeZoneId,
    Value<String?>? equipmentId,
    Value<String>? equipmentName,
    Value<String?>? equipmentJson,
    Value<double>? moonPhaseAngleDeg,
    Value<double>? moonIlluminatedFraction,
    Value<bool>? moonIsWaxing,
    Value<bool?>? moonIsUp,
    Value<double?>? moonAltitudeDeg,
    Value<String?>? weatherJson,
    Value<int?>? seeingRating,
    Value<int?>? transparencyRating,
    Value<double?>? skyMpsas,
    Value<String>? notes,
    Value<String>? attachmentsJson,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<int>? rowid,
  }) {
    return UserJournalEntriesCompanion(
      id: id ?? this.id,
      observedAtMs: observedAtMs ?? this.observedAtMs,
      observingDate: observingDate ?? this.observingDate,
      targetId: targetId ?? this.targetId,
      targetDesignation: targetDesignation ?? this.targetDesignation,
      targetSecondaryDesignation:
          targetSecondaryDesignation ?? this.targetSecondaryDesignation,
      targetEnglishName: targetEnglishName ?? this.targetEnglishName,
      targetChineseName: targetChineseName ?? this.targetChineseName,
      targetCategory: targetCategory ?? this.targetCategory,
      targetDsoType: targetDsoType ?? this.targetDsoType,
      targetMessierNumber: targetMessierNumber ?? this.targetMessierNumber,
      targetCaldwellNumber: targetCaldwellNumber ?? this.targetCaldwellNumber,
      targetSpectralType: targetSpectralType ?? this.targetSpectralType,
      observationKind: observationKind ?? this.observationKind,
      siteId: siteId ?? this.siteId,
      siteName: siteName ?? this.siteName,
      siteLatitudeDeg: siteLatitudeDeg ?? this.siteLatitudeDeg,
      siteLongitudeDeg: siteLongitudeDeg ?? this.siteLongitudeDeg,
      siteElevationM: siteElevationM ?? this.siteElevationM,
      siteTimeZoneId: siteTimeZoneId ?? this.siteTimeZoneId,
      equipmentId: equipmentId ?? this.equipmentId,
      equipmentName: equipmentName ?? this.equipmentName,
      equipmentJson: equipmentJson ?? this.equipmentJson,
      moonPhaseAngleDeg: moonPhaseAngleDeg ?? this.moonPhaseAngleDeg,
      moonIlluminatedFraction:
          moonIlluminatedFraction ?? this.moonIlluminatedFraction,
      moonIsWaxing: moonIsWaxing ?? this.moonIsWaxing,
      moonIsUp: moonIsUp ?? this.moonIsUp,
      moonAltitudeDeg: moonAltitudeDeg ?? this.moonAltitudeDeg,
      weatherJson: weatherJson ?? this.weatherJson,
      seeingRating: seeingRating ?? this.seeingRating,
      transparencyRating: transparencyRating ?? this.transparencyRating,
      skyMpsas: skyMpsas ?? this.skyMpsas,
      notes: notes ?? this.notes,
      attachmentsJson: attachmentsJson ?? this.attachmentsJson,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (observedAtMs.present) {
      map['observed_at_ms'] = Variable<int>(observedAtMs.value);
    }
    if (observingDate.present) {
      map['observing_date'] = Variable<String>(observingDate.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (targetDesignation.present) {
      map['target_designation'] = Variable<String>(targetDesignation.value);
    }
    if (targetSecondaryDesignation.present) {
      map['target_secondary_designation'] = Variable<String>(
        targetSecondaryDesignation.value,
      );
    }
    if (targetEnglishName.present) {
      map['target_english_name'] = Variable<String>(targetEnglishName.value);
    }
    if (targetChineseName.present) {
      map['target_chinese_name'] = Variable<String>(targetChineseName.value);
    }
    if (targetCategory.present) {
      map['target_category'] = Variable<String>(targetCategory.value);
    }
    if (targetDsoType.present) {
      map['target_dso_type'] = Variable<String>(targetDsoType.value);
    }
    if (targetMessierNumber.present) {
      map['target_messier_number'] = Variable<int>(targetMessierNumber.value);
    }
    if (targetCaldwellNumber.present) {
      map['target_caldwell_number'] = Variable<int>(targetCaldwellNumber.value);
    }
    if (targetSpectralType.present) {
      map['target_spectral_type'] = Variable<String>(targetSpectralType.value);
    }
    if (observationKind.present) {
      map['observation_kind'] = Variable<String>(observationKind.value);
    }
    if (siteId.present) {
      map['site_id'] = Variable<String>(siteId.value);
    }
    if (siteName.present) {
      map['site_name'] = Variable<String>(siteName.value);
    }
    if (siteLatitudeDeg.present) {
      map['site_latitude_deg'] = Variable<double>(siteLatitudeDeg.value);
    }
    if (siteLongitudeDeg.present) {
      map['site_longitude_deg'] = Variable<double>(siteLongitudeDeg.value);
    }
    if (siteElevationM.present) {
      map['site_elevation_m'] = Variable<double>(siteElevationM.value);
    }
    if (siteTimeZoneId.present) {
      map['site_time_zone_id'] = Variable<String>(siteTimeZoneId.value);
    }
    if (equipmentId.present) {
      map['equipment_id'] = Variable<String>(equipmentId.value);
    }
    if (equipmentName.present) {
      map['equipment_name'] = Variable<String>(equipmentName.value);
    }
    if (equipmentJson.present) {
      map['equipment_json'] = Variable<String>(equipmentJson.value);
    }
    if (moonPhaseAngleDeg.present) {
      map['moon_phase_angle_deg'] = Variable<double>(moonPhaseAngleDeg.value);
    }
    if (moonIlluminatedFraction.present) {
      map['moon_illuminated_fraction'] = Variable<double>(
        moonIlluminatedFraction.value,
      );
    }
    if (moonIsWaxing.present) {
      map['moon_is_waxing'] = Variable<bool>(moonIsWaxing.value);
    }
    if (moonIsUp.present) {
      map['moon_is_up'] = Variable<bool>(moonIsUp.value);
    }
    if (moonAltitudeDeg.present) {
      map['moon_altitude_deg'] = Variable<double>(moonAltitudeDeg.value);
    }
    if (weatherJson.present) {
      map['weather_json'] = Variable<String>(weatherJson.value);
    }
    if (seeingRating.present) {
      map['seeing_rating'] = Variable<int>(seeingRating.value);
    }
    if (transparencyRating.present) {
      map['transparency_rating'] = Variable<int>(transparencyRating.value);
    }
    if (skyMpsas.present) {
      map['sky_mpsas'] = Variable<double>(skyMpsas.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (attachmentsJson.present) {
      map['attachments_json'] = Variable<String>(attachmentsJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserJournalEntriesCompanion(')
          ..write('id: $id, ')
          ..write('observedAtMs: $observedAtMs, ')
          ..write('observingDate: $observingDate, ')
          ..write('targetId: $targetId, ')
          ..write('targetDesignation: $targetDesignation, ')
          ..write('targetSecondaryDesignation: $targetSecondaryDesignation, ')
          ..write('targetEnglishName: $targetEnglishName, ')
          ..write('targetChineseName: $targetChineseName, ')
          ..write('targetCategory: $targetCategory, ')
          ..write('targetDsoType: $targetDsoType, ')
          ..write('targetMessierNumber: $targetMessierNumber, ')
          ..write('targetCaldwellNumber: $targetCaldwellNumber, ')
          ..write('targetSpectralType: $targetSpectralType, ')
          ..write('observationKind: $observationKind, ')
          ..write('siteId: $siteId, ')
          ..write('siteName: $siteName, ')
          ..write('siteLatitudeDeg: $siteLatitudeDeg, ')
          ..write('siteLongitudeDeg: $siteLongitudeDeg, ')
          ..write('siteElevationM: $siteElevationM, ')
          ..write('siteTimeZoneId: $siteTimeZoneId, ')
          ..write('equipmentId: $equipmentId, ')
          ..write('equipmentName: $equipmentName, ')
          ..write('equipmentJson: $equipmentJson, ')
          ..write('moonPhaseAngleDeg: $moonPhaseAngleDeg, ')
          ..write('moonIlluminatedFraction: $moonIlluminatedFraction, ')
          ..write('moonIsWaxing: $moonIsWaxing, ')
          ..write('moonIsUp: $moonIsUp, ')
          ..write('moonAltitudeDeg: $moonAltitudeDeg, ')
          ..write('weatherJson: $weatherJson, ')
          ..write('seeingRating: $seeingRating, ')
          ..write('transparencyRating: $transparencyRating, ')
          ..write('skyMpsas: $skyMpsas, ')
          ..write('notes: $notes, ')
          ..write('attachmentsJson: $attachmentsJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$UserDatabase extends GeneratedDatabase {
  _$UserDatabase(QueryExecutor e) : super(e);
  $UserDatabaseManager get managers => $UserDatabaseManager(this);
  late final $UserSitesTable userSites = $UserSitesTable(this);
  late final $UserEquipmentTable userEquipment = $UserEquipmentTable(this);
  late final $UserDisplaySettingsTable userDisplaySettings =
      $UserDisplaySettingsTable(this);
  late final $UserPreferencesTable userPreferences = $UserPreferencesTable(
    this,
  );
  late final $UserJournalEntriesTable userJournalEntries =
      $UserJournalEntriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    userSites,
    userEquipment,
    userDisplaySettings,
    userPreferences,
    userJournalEntries,
  ];
}

typedef $$UserSitesTableCreateCompanionBuilder = UserSitesCompanion Function({
  required String id,
  required String name,
  required double latitudeDeg,
  required double longitudeDeg,
  required double elevationM,
  required String timeZoneId,
  Value<bool> timeZoneManual,
  Value<String?> unknownTimeZoneId,
  Value<String?> horizonJson,
  Value<String?> skyOverride,
  Value<int> sortOrder,
  required int updatedAt,
  Value<int?> deletedAt,
  Value<int> rowid,
});
typedef $$UserSitesTableUpdateCompanionBuilder = UserSitesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<double> latitudeDeg,
  Value<double> longitudeDeg,
  Value<double> elevationM,
  Value<String> timeZoneId,
  Value<bool> timeZoneManual,
  Value<String?> unknownTimeZoneId,
  Value<String?> horizonJson,
  Value<String?> skyOverride,
  Value<int> sortOrder,
  Value<int> updatedAt,
  Value<int?> deletedAt,
  Value<int> rowid,
});

class $$UserSitesTableFilterComposer
    extends Composer<_$UserDatabase, $UserSitesTable> {
  $$UserSitesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitudeDeg => $composableBuilder(
    column: $table.latitudeDeg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitudeDeg => $composableBuilder(
    column: $table.longitudeDeg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get elevationM => $composableBuilder(
    column: $table.elevationM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timeZoneId => $composableBuilder(
    column: $table.timeZoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get timeZoneManual => $composableBuilder(
    column: $table.timeZoneManual,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unknownTimeZoneId => $composableBuilder(
    column: $table.unknownTimeZoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get horizonJson => $composableBuilder(
    column: $table.horizonJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get skyOverride => $composableBuilder(
    column: $table.skyOverride,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserSitesTableOrderingComposer
    extends Composer<_$UserDatabase, $UserSitesTable> {
  $$UserSitesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitudeDeg => $composableBuilder(
    column: $table.latitudeDeg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitudeDeg => $composableBuilder(
    column: $table.longitudeDeg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get elevationM => $composableBuilder(
    column: $table.elevationM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timeZoneId => $composableBuilder(
    column: $table.timeZoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get timeZoneManual => $composableBuilder(
    column: $table.timeZoneManual,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unknownTimeZoneId => $composableBuilder(
    column: $table.unknownTimeZoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get horizonJson => $composableBuilder(
    column: $table.horizonJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get skyOverride => $composableBuilder(
    column: $table.skyOverride,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserSitesTableAnnotationComposer
    extends Composer<_$UserDatabase, $UserSitesTable> {
  $$UserSitesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<double> get latitudeDeg => $composableBuilder(
    column: $table.latitudeDeg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get longitudeDeg => $composableBuilder(
    column: $table.longitudeDeg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get elevationM => $composableBuilder(
    column: $table.elevationM,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timeZoneId => $composableBuilder(
    column: $table.timeZoneId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get timeZoneManual => $composableBuilder(
    column: $table.timeZoneManual,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unknownTimeZoneId => $composableBuilder(
    column: $table.unknownTimeZoneId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get horizonJson => $composableBuilder(
    column: $table.horizonJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get skyOverride => $composableBuilder(
    column: $table.skyOverride,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$UserSitesTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $UserSitesTable,
          UserSiteRow,
          $$UserSitesTableFilterComposer,
          $$UserSitesTableOrderingComposer,
          $$UserSitesTableAnnotationComposer,
          $$UserSitesTableCreateCompanionBuilder,
          $$UserSitesTableUpdateCompanionBuilder,
          (
            UserSiteRow,
            BaseReferences<_$UserDatabase, $UserSitesTable, UserSiteRow>,
          ),
          UserSiteRow,
          PrefetchHooks Function()
        > {
  $$UserSitesTableTableManager(_$UserDatabase db, $UserSitesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserSitesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserSitesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserSitesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<double> latitudeDeg = const Value.absent(),
                Value<double> longitudeDeg = const Value.absent(),
                Value<double> elevationM = const Value.absent(),
                Value<String> timeZoneId = const Value.absent(),
                Value<bool> timeZoneManual = const Value.absent(),
                Value<String?> unknownTimeZoneId = const Value.absent(),
                Value<String?> horizonJson = const Value.absent(),
                Value<String?> skyOverride = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserSitesCompanion(
                id: id,
                name: name,
                latitudeDeg: latitudeDeg,
                longitudeDeg: longitudeDeg,
                elevationM: elevationM,
                timeZoneId: timeZoneId,
                timeZoneManual: timeZoneManual,
                unknownTimeZoneId: unknownTimeZoneId,
                horizonJson: horizonJson,
                skyOverride: skyOverride,
                sortOrder: sortOrder,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required double latitudeDeg,
                required double longitudeDeg,
                required double elevationM,
                required String timeZoneId,
                Value<bool> timeZoneManual = const Value.absent(),
                Value<String?> unknownTimeZoneId = const Value.absent(),
                Value<String?> horizonJson = const Value.absent(),
                Value<String?> skyOverride = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserSitesCompanion.insert(
                id: id,
                name: name,
                latitudeDeg: latitudeDeg,
                longitudeDeg: longitudeDeg,
                elevationM: elevationM,
                timeZoneId: timeZoneId,
                timeZoneManual: timeZoneManual,
                unknownTimeZoneId: unknownTimeZoneId,
                horizonJson: horizonJson,
                skyOverride: skyOverride,
                sortOrder: sortOrder,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserSitesTable, UserSiteRow>(table),
                  BaseReferences<_$UserDatabase, $UserSitesTable, UserSiteRow>(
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

typedef $$UserSitesTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $UserSitesTable,
      UserSiteRow,
      $$UserSitesTableFilterComposer,
      $$UserSitesTableOrderingComposer,
      $$UserSitesTableAnnotationComposer,
      $$UserSitesTableCreateCompanionBuilder,
      $$UserSitesTableUpdateCompanionBuilder,
      (
        UserSiteRow,
        BaseReferences<_$UserDatabase, $UserSitesTable, UserSiteRow>,
      ),
      UserSiteRow,
      PrefetchHooks Function()
    >;
typedef $$UserEquipmentTableCreateCompanionBuilder =
    UserEquipmentCompanion Function({
      required String id,
      required String name,
      required String opticsKind,
      Value<double?> apertureMm,
      Value<double?> magnification,
      Value<double?> focalLengthMm,
      required double lightLossMag,
      Value<String> eyepiecesJson,
      Value<String?> cameraJson,
      Value<bool> hasEquatorialMount,
      Value<bool> hasGuider,
      Value<String> filtersJson,
      Value<String> spectrograph,
      Value<int> sortOrder,
      required int updatedAt,
      Value<int?> deletedAt,
      Value<int> rowid,
    });
typedef $$UserEquipmentTableUpdateCompanionBuilder =
    UserEquipmentCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> opticsKind,
      Value<double?> apertureMm,
      Value<double?> magnification,
      Value<double?> focalLengthMm,
      Value<double> lightLossMag,
      Value<String> eyepiecesJson,
      Value<String?> cameraJson,
      Value<bool> hasEquatorialMount,
      Value<bool> hasGuider,
      Value<String> filtersJson,
      Value<String> spectrograph,
      Value<int> sortOrder,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<int> rowid,
    });

class $$UserEquipmentTableFilterComposer
    extends Composer<_$UserDatabase, $UserEquipmentTable> {
  $$UserEquipmentTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opticsKind => $composableBuilder(
    column: $table.opticsKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get apertureMm => $composableBuilder(
    column: $table.apertureMm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get magnification => $composableBuilder(
    column: $table.magnification,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get focalLengthMm => $composableBuilder(
    column: $table.focalLengthMm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lightLossMag => $composableBuilder(
    column: $table.lightLossMag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get eyepiecesJson => $composableBuilder(
    column: $table.eyepiecesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cameraJson => $composableBuilder(
    column: $table.cameraJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasEquatorialMount => $composableBuilder(
    column: $table.hasEquatorialMount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasGuider => $composableBuilder(
    column: $table.hasGuider,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filtersJson => $composableBuilder(
    column: $table.filtersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get spectrograph => $composableBuilder(
    column: $table.spectrograph,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserEquipmentTableOrderingComposer
    extends Composer<_$UserDatabase, $UserEquipmentTable> {
  $$UserEquipmentTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opticsKind => $composableBuilder(
    column: $table.opticsKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get apertureMm => $composableBuilder(
    column: $table.apertureMm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get magnification => $composableBuilder(
    column: $table.magnification,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get focalLengthMm => $composableBuilder(
    column: $table.focalLengthMm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lightLossMag => $composableBuilder(
    column: $table.lightLossMag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eyepiecesJson => $composableBuilder(
    column: $table.eyepiecesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cameraJson => $composableBuilder(
    column: $table.cameraJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasEquatorialMount => $composableBuilder(
    column: $table.hasEquatorialMount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasGuider => $composableBuilder(
    column: $table.hasGuider,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filtersJson => $composableBuilder(
    column: $table.filtersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get spectrograph => $composableBuilder(
    column: $table.spectrograph,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserEquipmentTableAnnotationComposer
    extends Composer<_$UserDatabase, $UserEquipmentTable> {
  $$UserEquipmentTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get opticsKind => $composableBuilder(
    column: $table.opticsKind,
    builder: (column) => column,
  );

  GeneratedColumn<double> get apertureMm => $composableBuilder(
    column: $table.apertureMm,
    builder: (column) => column,
  );

  GeneratedColumn<double> get magnification => $composableBuilder(
    column: $table.magnification,
    builder: (column) => column,
  );

  GeneratedColumn<double> get focalLengthMm => $composableBuilder(
    column: $table.focalLengthMm,
    builder: (column) => column,
  );

  GeneratedColumn<double> get lightLossMag => $composableBuilder(
    column: $table.lightLossMag,
    builder: (column) => column,
  );

  GeneratedColumn<String> get eyepiecesJson => $composableBuilder(
    column: $table.eyepiecesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cameraJson => $composableBuilder(
    column: $table.cameraJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasEquatorialMount => $composableBuilder(
    column: $table.hasEquatorialMount,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasGuider =>
      $composableBuilder(column: $table.hasGuider, builder: (column) => column);

  GeneratedColumn<String> get filtersJson => $composableBuilder(
    column: $table.filtersJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get spectrograph => $composableBuilder(
    column: $table.spectrograph,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$UserEquipmentTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $UserEquipmentTable,
          UserEquipmentRow,
          $$UserEquipmentTableFilterComposer,
          $$UserEquipmentTableOrderingComposer,
          $$UserEquipmentTableAnnotationComposer,
          $$UserEquipmentTableCreateCompanionBuilder,
          $$UserEquipmentTableUpdateCompanionBuilder,
          (
            UserEquipmentRow,
            BaseReferences<
              _$UserDatabase,
              $UserEquipmentTable,
              UserEquipmentRow
            >,
          ),
          UserEquipmentRow,
          PrefetchHooks Function()
        > {
  $$UserEquipmentTableTableManager(_$UserDatabase db, $UserEquipmentTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserEquipmentTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserEquipmentTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserEquipmentTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> opticsKind = const Value.absent(),
                Value<double?> apertureMm = const Value.absent(),
                Value<double?> magnification = const Value.absent(),
                Value<double?> focalLengthMm = const Value.absent(),
                Value<double> lightLossMag = const Value.absent(),
                Value<String> eyepiecesJson = const Value.absent(),
                Value<String?> cameraJson = const Value.absent(),
                Value<bool> hasEquatorialMount = const Value.absent(),
                Value<bool> hasGuider = const Value.absent(),
                Value<String> filtersJson = const Value.absent(),
                Value<String> spectrograph = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserEquipmentCompanion(
                id: id,
                name: name,
                opticsKind: opticsKind,
                apertureMm: apertureMm,
                magnification: magnification,
                focalLengthMm: focalLengthMm,
                lightLossMag: lightLossMag,
                eyepiecesJson: eyepiecesJson,
                cameraJson: cameraJson,
                hasEquatorialMount: hasEquatorialMount,
                hasGuider: hasGuider,
                filtersJson: filtersJson,
                spectrograph: spectrograph,
                sortOrder: sortOrder,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String opticsKind,
                Value<double?> apertureMm = const Value.absent(),
                Value<double?> magnification = const Value.absent(),
                Value<double?> focalLengthMm = const Value.absent(),
                required double lightLossMag,
                Value<String> eyepiecesJson = const Value.absent(),
                Value<String?> cameraJson = const Value.absent(),
                Value<bool> hasEquatorialMount = const Value.absent(),
                Value<bool> hasGuider = const Value.absent(),
                Value<String> filtersJson = const Value.absent(),
                Value<String> spectrograph = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserEquipmentCompanion.insert(
                id: id,
                name: name,
                opticsKind: opticsKind,
                apertureMm: apertureMm,
                magnification: magnification,
                focalLengthMm: focalLengthMm,
                lightLossMag: lightLossMag,
                eyepiecesJson: eyepiecesJson,
                cameraJson: cameraJson,
                hasEquatorialMount: hasEquatorialMount,
                hasGuider: hasGuider,
                filtersJson: filtersJson,
                spectrograph: spectrograph,
                sortOrder: sortOrder,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserEquipmentTable, UserEquipmentRow>(table),
                  BaseReferences<
                    _$UserDatabase,
                    $UserEquipmentTable,
                    UserEquipmentRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserEquipmentTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $UserEquipmentTable,
      UserEquipmentRow,
      $$UserEquipmentTableFilterComposer,
      $$UserEquipmentTableOrderingComposer,
      $$UserEquipmentTableAnnotationComposer,
      $$UserEquipmentTableCreateCompanionBuilder,
      $$UserEquipmentTableUpdateCompanionBuilder,
      (
        UserEquipmentRow,
        BaseReferences<_$UserDatabase, $UserEquipmentTable, UserEquipmentRow>,
      ),
      UserEquipmentRow,
      PrefetchHooks Function()
    >;
typedef $$UserDisplaySettingsTableCreateCompanionBuilder =
    UserDisplaySettingsCompanion Function({
      required String id,
      required String appearance,
      required double redBrightness,
      required String textSize,
      required String lastNonRedAppearance,
      Value<bool> weatherForecastEnabled,
      required int updatedAt,
      Value<int?> deletedAt,
      Value<int> rowid,
    });
typedef $$UserDisplaySettingsTableUpdateCompanionBuilder =
    UserDisplaySettingsCompanion Function({
      Value<String> id,
      Value<String> appearance,
      Value<double> redBrightness,
      Value<String> textSize,
      Value<String> lastNonRedAppearance,
      Value<bool> weatherForecastEnabled,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<int> rowid,
    });

class $$UserDisplaySettingsTableFilterComposer
    extends Composer<_$UserDatabase, $UserDisplaySettingsTable> {
  $$UserDisplaySettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get appearance => $composableBuilder(
    column: $table.appearance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get redBrightness => $composableBuilder(
    column: $table.redBrightness,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get textSize => $composableBuilder(
    column: $table.textSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastNonRedAppearance => $composableBuilder(
    column: $table.lastNonRedAppearance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get weatherForecastEnabled => $composableBuilder(
    column: $table.weatherForecastEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserDisplaySettingsTableOrderingComposer
    extends Composer<_$UserDatabase, $UserDisplaySettingsTable> {
  $$UserDisplaySettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get appearance => $composableBuilder(
    column: $table.appearance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get redBrightness => $composableBuilder(
    column: $table.redBrightness,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get textSize => $composableBuilder(
    column: $table.textSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastNonRedAppearance => $composableBuilder(
    column: $table.lastNonRedAppearance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get weatherForecastEnabled => $composableBuilder(
    column: $table.weatherForecastEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserDisplaySettingsTableAnnotationComposer
    extends Composer<_$UserDatabase, $UserDisplaySettingsTable> {
  $$UserDisplaySettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get appearance => $composableBuilder(
    column: $table.appearance,
    builder: (column) => column,
  );

  GeneratedColumn<double> get redBrightness => $composableBuilder(
    column: $table.redBrightness,
    builder: (column) => column,
  );

  GeneratedColumn<String> get textSize =>
      $composableBuilder(column: $table.textSize, builder: (column) => column);

  GeneratedColumn<String> get lastNonRedAppearance => $composableBuilder(
    column: $table.lastNonRedAppearance,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get weatherForecastEnabled => $composableBuilder(
    column: $table.weatherForecastEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$UserDisplaySettingsTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $UserDisplaySettingsTable,
          UserDisplaySettingsRow,
          $$UserDisplaySettingsTableFilterComposer,
          $$UserDisplaySettingsTableOrderingComposer,
          $$UserDisplaySettingsTableAnnotationComposer,
          $$UserDisplaySettingsTableCreateCompanionBuilder,
          $$UserDisplaySettingsTableUpdateCompanionBuilder,
          (
            UserDisplaySettingsRow,
            BaseReferences<
              _$UserDatabase,
              $UserDisplaySettingsTable,
              UserDisplaySettingsRow
            >,
          ),
          UserDisplaySettingsRow,
          PrefetchHooks Function()
        > {
  $$UserDisplaySettingsTableTableManager(
    _$UserDatabase db,
    $UserDisplaySettingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserDisplaySettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserDisplaySettingsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$UserDisplaySettingsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> appearance = const Value.absent(),
                Value<double> redBrightness = const Value.absent(),
                Value<String> textSize = const Value.absent(),
                Value<String> lastNonRedAppearance = const Value.absent(),
                Value<bool> weatherForecastEnabled = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserDisplaySettingsCompanion(
                id: id,
                appearance: appearance,
                redBrightness: redBrightness,
                textSize: textSize,
                lastNonRedAppearance: lastNonRedAppearance,
                weatherForecastEnabled: weatherForecastEnabled,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String appearance,
                required double redBrightness,
                required String textSize,
                required String lastNonRedAppearance,
                Value<bool> weatherForecastEnabled = const Value.absent(),
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserDisplaySettingsCompanion.insert(
                id: id,
                appearance: appearance,
                redBrightness: redBrightness,
                textSize: textSize,
                lastNonRedAppearance: lastNonRedAppearance,
                weatherForecastEnabled: weatherForecastEnabled,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $UserDisplaySettingsTable,
                    UserDisplaySettingsRow
                  >(table),
                  BaseReferences<
                    _$UserDatabase,
                    $UserDisplaySettingsTable,
                    UserDisplaySettingsRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserDisplaySettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $UserDisplaySettingsTable,
      UserDisplaySettingsRow,
      $$UserDisplaySettingsTableFilterComposer,
      $$UserDisplaySettingsTableOrderingComposer,
      $$UserDisplaySettingsTableAnnotationComposer,
      $$UserDisplaySettingsTableCreateCompanionBuilder,
      $$UserDisplaySettingsTableUpdateCompanionBuilder,
      (
        UserDisplaySettingsRow,
        BaseReferences<
          _$UserDatabase,
          $UserDisplaySettingsTable,
          UserDisplaySettingsRow
        >,
      ),
      UserDisplaySettingsRow,
      PrefetchHooks Function()
    >;
typedef $$UserPreferencesTableCreateCompanionBuilder =
    UserPreferencesCompanion Function({
      required String id,
      Value<String?> value,
      required int updatedAt,
      Value<int?> deletedAt,
      Value<int> rowid,
    });
typedef $$UserPreferencesTableUpdateCompanionBuilder =
    UserPreferencesCompanion Function({
      Value<String> id,
      Value<String?> value,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<int> rowid,
    });

class $$UserPreferencesTableFilterComposer
    extends Composer<_$UserDatabase, $UserPreferencesTable> {
  $$UserPreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserPreferencesTableOrderingComposer
    extends Composer<_$UserDatabase, $UserPreferencesTable> {
  $$UserPreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserPreferencesTableAnnotationComposer
    extends Composer<_$UserDatabase, $UserPreferencesTable> {
  $$UserPreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$UserPreferencesTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $UserPreferencesTable,
          UserPreferenceRow,
          $$UserPreferencesTableFilterComposer,
          $$UserPreferencesTableOrderingComposer,
          $$UserPreferencesTableAnnotationComposer,
          $$UserPreferencesTableCreateCompanionBuilder,
          $$UserPreferencesTableUpdateCompanionBuilder,
          (
            UserPreferenceRow,
            BaseReferences<
              _$UserDatabase,
              $UserPreferencesTable,
              UserPreferenceRow
            >,
          ),
          UserPreferenceRow,
          PrefetchHooks Function()
        > {
  $$UserPreferencesTableTableManager(
    _$UserDatabase db,
    $UserPreferencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserPreferencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserPreferencesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserPreferencesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> value = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserPreferencesCompanion(
                id: id,
                value: value,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> value = const Value.absent(),
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserPreferencesCompanion.insert(
                id: id,
                value: value,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserPreferencesTable, UserPreferenceRow>(table),
                  BaseReferences<
                    _$UserDatabase,
                    $UserPreferencesTable,
                    UserPreferenceRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserPreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $UserPreferencesTable,
      UserPreferenceRow,
      $$UserPreferencesTableFilterComposer,
      $$UserPreferencesTableOrderingComposer,
      $$UserPreferencesTableAnnotationComposer,
      $$UserPreferencesTableCreateCompanionBuilder,
      $$UserPreferencesTableUpdateCompanionBuilder,
      (
        UserPreferenceRow,
        BaseReferences<
          _$UserDatabase,
          $UserPreferencesTable,
          UserPreferenceRow
        >,
      ),
      UserPreferenceRow,
      PrefetchHooks Function()
    >;
typedef $$UserJournalEntriesTableCreateCompanionBuilder =
    UserJournalEntriesCompanion Function({
      required String id,
      required int observedAtMs,
      required String observingDate,
      required String targetId,
      required String targetDesignation,
      Value<String?> targetSecondaryDesignation,
      Value<String?> targetEnglishName,
      Value<String?> targetChineseName,
      Value<String?> targetCategory,
      Value<String?> targetDsoType,
      Value<int?> targetMessierNumber,
      Value<int?> targetCaldwellNumber,
      Value<String?> targetSpectralType,
      Value<String> observationKind,
      Value<String?> siteId,
      required String siteName,
      required double siteLatitudeDeg,
      required double siteLongitudeDeg,
      required double siteElevationM,
      required String siteTimeZoneId,
      Value<String?> equipmentId,
      required String equipmentName,
      Value<String?> equipmentJson,
      required double moonPhaseAngleDeg,
      required double moonIlluminatedFraction,
      required bool moonIsWaxing,
      Value<bool?> moonIsUp,
      Value<double?> moonAltitudeDeg,
      Value<String?> weatherJson,
      Value<int?> seeingRating,
      Value<int?> transparencyRating,
      Value<double?> skyMpsas,
      Value<String> notes,
      Value<String> attachmentsJson,
      required int updatedAt,
      Value<int?> deletedAt,
      Value<int> rowid,
    });
typedef $$UserJournalEntriesTableUpdateCompanionBuilder =
    UserJournalEntriesCompanion Function({
      Value<String> id,
      Value<int> observedAtMs,
      Value<String> observingDate,
      Value<String> targetId,
      Value<String> targetDesignation,
      Value<String?> targetSecondaryDesignation,
      Value<String?> targetEnglishName,
      Value<String?> targetChineseName,
      Value<String?> targetCategory,
      Value<String?> targetDsoType,
      Value<int?> targetMessierNumber,
      Value<int?> targetCaldwellNumber,
      Value<String?> targetSpectralType,
      Value<String> observationKind,
      Value<String?> siteId,
      Value<String> siteName,
      Value<double> siteLatitudeDeg,
      Value<double> siteLongitudeDeg,
      Value<double> siteElevationM,
      Value<String> siteTimeZoneId,
      Value<String?> equipmentId,
      Value<String> equipmentName,
      Value<String?> equipmentJson,
      Value<double> moonPhaseAngleDeg,
      Value<double> moonIlluminatedFraction,
      Value<bool> moonIsWaxing,
      Value<bool?> moonIsUp,
      Value<double?> moonAltitudeDeg,
      Value<String?> weatherJson,
      Value<int?> seeingRating,
      Value<int?> transparencyRating,
      Value<double?> skyMpsas,
      Value<String> notes,
      Value<String> attachmentsJson,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<int> rowid,
    });

class $$UserJournalEntriesTableFilterComposer
    extends Composer<_$UserDatabase, $UserJournalEntriesTable> {
  $$UserJournalEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get observedAtMs => $composableBuilder(
    column: $table.observedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observingDate => $composableBuilder(
    column: $table.observingDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetDesignation => $composableBuilder(
    column: $table.targetDesignation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetSecondaryDesignation => $composableBuilder(
    column: $table.targetSecondaryDesignation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetEnglishName => $composableBuilder(
    column: $table.targetEnglishName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetChineseName => $composableBuilder(
    column: $table.targetChineseName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetCategory => $composableBuilder(
    column: $table.targetCategory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetDsoType => $composableBuilder(
    column: $table.targetDsoType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetMessierNumber => $composableBuilder(
    column: $table.targetMessierNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetCaldwellNumber => $composableBuilder(
    column: $table.targetCaldwellNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetSpectralType => $composableBuilder(
    column: $table.targetSpectralType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observationKind => $composableBuilder(
    column: $table.observationKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get siteId => $composableBuilder(
    column: $table.siteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get siteName => $composableBuilder(
    column: $table.siteName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get siteLatitudeDeg => $composableBuilder(
    column: $table.siteLatitudeDeg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get siteLongitudeDeg => $composableBuilder(
    column: $table.siteLongitudeDeg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get siteElevationM => $composableBuilder(
    column: $table.siteElevationM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get siteTimeZoneId => $composableBuilder(
    column: $table.siteTimeZoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get equipmentId => $composableBuilder(
    column: $table.equipmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get equipmentName => $composableBuilder(
    column: $table.equipmentName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get equipmentJson => $composableBuilder(
    column: $table.equipmentJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get moonPhaseAngleDeg => $composableBuilder(
    column: $table.moonPhaseAngleDeg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get moonIlluminatedFraction => $composableBuilder(
    column: $table.moonIlluminatedFraction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get moonIsWaxing => $composableBuilder(
    column: $table.moonIsWaxing,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get moonIsUp => $composableBuilder(
    column: $table.moonIsUp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get moonAltitudeDeg => $composableBuilder(
    column: $table.moonAltitudeDeg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get weatherJson => $composableBuilder(
    column: $table.weatherJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seeingRating => $composableBuilder(
    column: $table.seeingRating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get transparencyRating => $composableBuilder(
    column: $table.transparencyRating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get skyMpsas => $composableBuilder(
    column: $table.skyMpsas,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attachmentsJson => $composableBuilder(
    column: $table.attachmentsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserJournalEntriesTableOrderingComposer
    extends Composer<_$UserDatabase, $UserJournalEntriesTable> {
  $$UserJournalEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get observedAtMs => $composableBuilder(
    column: $table.observedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observingDate => $composableBuilder(
    column: $table.observingDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetDesignation => $composableBuilder(
    column: $table.targetDesignation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetSecondaryDesignation => $composableBuilder(
    column: $table.targetSecondaryDesignation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetEnglishName => $composableBuilder(
    column: $table.targetEnglishName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetChineseName => $composableBuilder(
    column: $table.targetChineseName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetCategory => $composableBuilder(
    column: $table.targetCategory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetDsoType => $composableBuilder(
    column: $table.targetDsoType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetMessierNumber => $composableBuilder(
    column: $table.targetMessierNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetCaldwellNumber => $composableBuilder(
    column: $table.targetCaldwellNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetSpectralType => $composableBuilder(
    column: $table.targetSpectralType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observationKind => $composableBuilder(
    column: $table.observationKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get siteId => $composableBuilder(
    column: $table.siteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get siteName => $composableBuilder(
    column: $table.siteName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get siteLatitudeDeg => $composableBuilder(
    column: $table.siteLatitudeDeg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get siteLongitudeDeg => $composableBuilder(
    column: $table.siteLongitudeDeg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get siteElevationM => $composableBuilder(
    column: $table.siteElevationM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get siteTimeZoneId => $composableBuilder(
    column: $table.siteTimeZoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get equipmentId => $composableBuilder(
    column: $table.equipmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get equipmentName => $composableBuilder(
    column: $table.equipmentName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get equipmentJson => $composableBuilder(
    column: $table.equipmentJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get moonPhaseAngleDeg => $composableBuilder(
    column: $table.moonPhaseAngleDeg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get moonIlluminatedFraction => $composableBuilder(
    column: $table.moonIlluminatedFraction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get moonIsWaxing => $composableBuilder(
    column: $table.moonIsWaxing,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get moonIsUp => $composableBuilder(
    column: $table.moonIsUp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get moonAltitudeDeg => $composableBuilder(
    column: $table.moonAltitudeDeg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get weatherJson => $composableBuilder(
    column: $table.weatherJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seeingRating => $composableBuilder(
    column: $table.seeingRating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get transparencyRating => $composableBuilder(
    column: $table.transparencyRating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get skyMpsas => $composableBuilder(
    column: $table.skyMpsas,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attachmentsJson => $composableBuilder(
    column: $table.attachmentsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserJournalEntriesTableAnnotationComposer
    extends Composer<_$UserDatabase, $UserJournalEntriesTable> {
  $$UserJournalEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get observedAtMs => $composableBuilder(
    column: $table.observedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get observingDate => $composableBuilder(
    column: $table.observingDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get targetDesignation => $composableBuilder(
    column: $table.targetDesignation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetSecondaryDesignation => $composableBuilder(
    column: $table.targetSecondaryDesignation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetEnglishName => $composableBuilder(
    column: $table.targetEnglishName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetChineseName => $composableBuilder(
    column: $table.targetChineseName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetCategory => $composableBuilder(
    column: $table.targetCategory,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetDsoType => $composableBuilder(
    column: $table.targetDsoType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get targetMessierNumber => $composableBuilder(
    column: $table.targetMessierNumber,
    builder: (column) => column,
  );

  GeneratedColumn<int> get targetCaldwellNumber => $composableBuilder(
    column: $table.targetCaldwellNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetSpectralType => $composableBuilder(
    column: $table.targetSpectralType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get observationKind => $composableBuilder(
    column: $table.observationKind,
    builder: (column) => column,
  );

  GeneratedColumn<String> get siteId =>
      $composableBuilder(column: $table.siteId, builder: (column) => column);

  GeneratedColumn<String> get siteName =>
      $composableBuilder(column: $table.siteName, builder: (column) => column);

  GeneratedColumn<double> get siteLatitudeDeg => $composableBuilder(
    column: $table.siteLatitudeDeg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get siteLongitudeDeg => $composableBuilder(
    column: $table.siteLongitudeDeg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get siteElevationM => $composableBuilder(
    column: $table.siteElevationM,
    builder: (column) => column,
  );

  GeneratedColumn<String> get siteTimeZoneId => $composableBuilder(
    column: $table.siteTimeZoneId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get equipmentId => $composableBuilder(
    column: $table.equipmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get equipmentName => $composableBuilder(
    column: $table.equipmentName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get equipmentJson => $composableBuilder(
    column: $table.equipmentJson,
    builder: (column) => column,
  );

  GeneratedColumn<double> get moonPhaseAngleDeg => $composableBuilder(
    column: $table.moonPhaseAngleDeg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get moonIlluminatedFraction => $composableBuilder(
    column: $table.moonIlluminatedFraction,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get moonIsWaxing => $composableBuilder(
    column: $table.moonIsWaxing,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get moonIsUp =>
      $composableBuilder(column: $table.moonIsUp, builder: (column) => column);

  GeneratedColumn<double> get moonAltitudeDeg => $composableBuilder(
    column: $table.moonAltitudeDeg,
    builder: (column) => column,
  );

  GeneratedColumn<String> get weatherJson => $composableBuilder(
    column: $table.weatherJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get seeingRating => $composableBuilder(
    column: $table.seeingRating,
    builder: (column) => column,
  );

  GeneratedColumn<int> get transparencyRating => $composableBuilder(
    column: $table.transparencyRating,
    builder: (column) => column,
  );

  GeneratedColumn<double> get skyMpsas =>
      $composableBuilder(column: $table.skyMpsas, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get attachmentsJson => $composableBuilder(
    column: $table.attachmentsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$UserJournalEntriesTableTableManager
    extends
        RootTableManager<
          _$UserDatabase,
          $UserJournalEntriesTable,
          UserJournalEntryRow,
          $$UserJournalEntriesTableFilterComposer,
          $$UserJournalEntriesTableOrderingComposer,
          $$UserJournalEntriesTableAnnotationComposer,
          $$UserJournalEntriesTableCreateCompanionBuilder,
          $$UserJournalEntriesTableUpdateCompanionBuilder,
          (
            UserJournalEntryRow,
            BaseReferences<
              _$UserDatabase,
              $UserJournalEntriesTable,
              UserJournalEntryRow
            >,
          ),
          UserJournalEntryRow,
          PrefetchHooks Function()
        > {
  $$UserJournalEntriesTableTableManager(
    _$UserDatabase db,
    $UserJournalEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserJournalEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserJournalEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserJournalEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> observedAtMs = const Value.absent(),
                Value<String> observingDate = const Value.absent(),
                Value<String> targetId = const Value.absent(),
                Value<String> targetDesignation = const Value.absent(),
                Value<String?> targetSecondaryDesignation =
                    const Value.absent(),
                Value<String?> targetEnglishName = const Value.absent(),
                Value<String?> targetChineseName = const Value.absent(),
                Value<String?> targetCategory = const Value.absent(),
                Value<String?> targetDsoType = const Value.absent(),
                Value<int?> targetMessierNumber = const Value.absent(),
                Value<int?> targetCaldwellNumber = const Value.absent(),
                Value<String?> targetSpectralType = const Value.absent(),
                Value<String> observationKind = const Value.absent(),
                Value<String?> siteId = const Value.absent(),
                Value<String> siteName = const Value.absent(),
                Value<double> siteLatitudeDeg = const Value.absent(),
                Value<double> siteLongitudeDeg = const Value.absent(),
                Value<double> siteElevationM = const Value.absent(),
                Value<String> siteTimeZoneId = const Value.absent(),
                Value<String?> equipmentId = const Value.absent(),
                Value<String> equipmentName = const Value.absent(),
                Value<String?> equipmentJson = const Value.absent(),
                Value<double> moonPhaseAngleDeg = const Value.absent(),
                Value<double> moonIlluminatedFraction = const Value.absent(),
                Value<bool> moonIsWaxing = const Value.absent(),
                Value<bool?> moonIsUp = const Value.absent(),
                Value<double?> moonAltitudeDeg = const Value.absent(),
                Value<String?> weatherJson = const Value.absent(),
                Value<int?> seeingRating = const Value.absent(),
                Value<int?> transparencyRating = const Value.absent(),
                Value<double?> skyMpsas = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<String> attachmentsJson = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserJournalEntriesCompanion(
                id: id,
                observedAtMs: observedAtMs,
                observingDate: observingDate,
                targetId: targetId,
                targetDesignation: targetDesignation,
                targetSecondaryDesignation: targetSecondaryDesignation,
                targetEnglishName: targetEnglishName,
                targetChineseName: targetChineseName,
                targetCategory: targetCategory,
                targetDsoType: targetDsoType,
                targetMessierNumber: targetMessierNumber,
                targetCaldwellNumber: targetCaldwellNumber,
                targetSpectralType: targetSpectralType,
                observationKind: observationKind,
                siteId: siteId,
                siteName: siteName,
                siteLatitudeDeg: siteLatitudeDeg,
                siteLongitudeDeg: siteLongitudeDeg,
                siteElevationM: siteElevationM,
                siteTimeZoneId: siteTimeZoneId,
                equipmentId: equipmentId,
                equipmentName: equipmentName,
                equipmentJson: equipmentJson,
                moonPhaseAngleDeg: moonPhaseAngleDeg,
                moonIlluminatedFraction: moonIlluminatedFraction,
                moonIsWaxing: moonIsWaxing,
                moonIsUp: moonIsUp,
                moonAltitudeDeg: moonAltitudeDeg,
                weatherJson: weatherJson,
                seeingRating: seeingRating,
                transparencyRating: transparencyRating,
                skyMpsas: skyMpsas,
                notes: notes,
                attachmentsJson: attachmentsJson,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int observedAtMs,
                required String observingDate,
                required String targetId,
                required String targetDesignation,
                Value<String?> targetSecondaryDesignation =
                    const Value.absent(),
                Value<String?> targetEnglishName = const Value.absent(),
                Value<String?> targetChineseName = const Value.absent(),
                Value<String?> targetCategory = const Value.absent(),
                Value<String?> targetDsoType = const Value.absent(),
                Value<int?> targetMessierNumber = const Value.absent(),
                Value<int?> targetCaldwellNumber = const Value.absent(),
                Value<String?> targetSpectralType = const Value.absent(),
                Value<String> observationKind = const Value.absent(),
                Value<String?> siteId = const Value.absent(),
                required String siteName,
                required double siteLatitudeDeg,
                required double siteLongitudeDeg,
                required double siteElevationM,
                required String siteTimeZoneId,
                Value<String?> equipmentId = const Value.absent(),
                required String equipmentName,
                Value<String?> equipmentJson = const Value.absent(),
                required double moonPhaseAngleDeg,
                required double moonIlluminatedFraction,
                required bool moonIsWaxing,
                Value<bool?> moonIsUp = const Value.absent(),
                Value<double?> moonAltitudeDeg = const Value.absent(),
                Value<String?> weatherJson = const Value.absent(),
                Value<int?> seeingRating = const Value.absent(),
                Value<int?> transparencyRating = const Value.absent(),
                Value<double?> skyMpsas = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<String> attachmentsJson = const Value.absent(),
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserJournalEntriesCompanion.insert(
                id: id,
                observedAtMs: observedAtMs,
                observingDate: observingDate,
                targetId: targetId,
                targetDesignation: targetDesignation,
                targetSecondaryDesignation: targetSecondaryDesignation,
                targetEnglishName: targetEnglishName,
                targetChineseName: targetChineseName,
                targetCategory: targetCategory,
                targetDsoType: targetDsoType,
                targetMessierNumber: targetMessierNumber,
                targetCaldwellNumber: targetCaldwellNumber,
                targetSpectralType: targetSpectralType,
                observationKind: observationKind,
                siteId: siteId,
                siteName: siteName,
                siteLatitudeDeg: siteLatitudeDeg,
                siteLongitudeDeg: siteLongitudeDeg,
                siteElevationM: siteElevationM,
                siteTimeZoneId: siteTimeZoneId,
                equipmentId: equipmentId,
                equipmentName: equipmentName,
                equipmentJson: equipmentJson,
                moonPhaseAngleDeg: moonPhaseAngleDeg,
                moonIlluminatedFraction: moonIlluminatedFraction,
                moonIsWaxing: moonIsWaxing,
                moonIsUp: moonIsUp,
                moonAltitudeDeg: moonAltitudeDeg,
                weatherJson: weatherJson,
                seeingRating: seeingRating,
                transparencyRating: transparencyRating,
                skyMpsas: skyMpsas,
                notes: notes,
                attachmentsJson: attachmentsJson,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserJournalEntriesTable, UserJournalEntryRow>(
                    table,
                  ),
                  BaseReferences<
                    _$UserDatabase,
                    $UserJournalEntriesTable,
                    UserJournalEntryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserJournalEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$UserDatabase,
      $UserJournalEntriesTable,
      UserJournalEntryRow,
      $$UserJournalEntriesTableFilterComposer,
      $$UserJournalEntriesTableOrderingComposer,
      $$UserJournalEntriesTableAnnotationComposer,
      $$UserJournalEntriesTableCreateCompanionBuilder,
      $$UserJournalEntriesTableUpdateCompanionBuilder,
      (
        UserJournalEntryRow,
        BaseReferences<
          _$UserDatabase,
          $UserJournalEntriesTable,
          UserJournalEntryRow
        >,
      ),
      UserJournalEntryRow,
      PrefetchHooks Function()
    >;

class $UserDatabaseManager {
  final _$UserDatabase _db;
  $UserDatabaseManager(this._db);
  $$UserSitesTableTableManager get userSites =>
      $$UserSitesTableTableManager(_db, _db.userSites);
  $$UserEquipmentTableTableManager get userEquipment =>
      $$UserEquipmentTableTableManager(_db, _db.userEquipment);
  $$UserDisplaySettingsTableTableManager get userDisplaySettings =>
      $$UserDisplaySettingsTableTableManager(_db, _db.userDisplaySettings);
  $$UserPreferencesTableTableManager get userPreferences =>
      $$UserPreferencesTableTableManager(_db, _db.userPreferences);
  $$UserJournalEntriesTableTableManager get userJournalEntries =>
      $$UserJournalEntriesTableTableManager(_db, _db.userJournalEntries);
}
