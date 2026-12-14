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
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    userSites,
    userEquipment,
    userDisplaySettings,
    userPreferences,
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
}
