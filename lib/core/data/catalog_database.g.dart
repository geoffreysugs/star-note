// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'catalog_database.dart';

// ignore_for_file: type=lint
class $MetaTable extends Meta with TableInfo<$MetaTable, CatalogMetaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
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
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<CatalogMetaRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  CatalogMetaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CatalogMetaRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $MetaTable createAlias(String alias) {
    return $MetaTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class CatalogMetaRow extends DataClass implements Insertable<CatalogMetaRow> {
  final String key;
  final String value;
  const CatalogMetaRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  MetaCompanion toCompanion(bool nullToAbsent) {
    return MetaCompanion(key: Value(key), value: Value(value));
  }

  factory CatalogMetaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CatalogMetaRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  CatalogMetaRow copyWith({String? key, String? value}) =>
      CatalogMetaRow(key: key ?? this.key, value: value ?? this.value);
  CatalogMetaRow copyWithCompanion(MetaCompanion data) {
    return CatalogMetaRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CatalogMetaRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CatalogMetaRow &&
          other.key == this.key &&
          other.value == this.value);
}

class MetaCompanion extends UpdateCompanion<CatalogMetaRow> {
  final Value<String> key;
  final Value<String> value;
  const MetaCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
  });
  MetaCompanion.insert({required String key, required String value})
    : key = Value(key),
      value = Value(value);
  static Insertable<CatalogMetaRow> custom({
    Expression<String>? key,
    Expression<String>? value,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
    });
  }

  MetaCompanion copyWith({Value<String>? key, Value<String>? value}) {
    return MetaCompanion(key: key ?? this.key, value: value ?? this.value);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MetaCompanion(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }
}

class $DsoTable extends Dso with TableInfo<$DsoTable, DsoRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DsoTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _desMeta = const VerificationMeta('des');
  @override
  late final GeneratedColumn<String> des = GeneratedColumn<String>(
    'des',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messierMeta = const VerificationMeta(
    'messier',
  );
  @override
  late final GeneratedColumn<int> messier = GeneratedColumn<int>(
    'messier',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _caldwellMeta = const VerificationMeta(
    'caldwell',
  );
  @override
  late final GeneratedColumn<int> caldwell = GeneratedColumn<int>(
    'caldwell',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _raMeta = const VerificationMeta('ra');
  @override
  late final GeneratedColumn<double> ra = GeneratedColumn<double>(
    'ra',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _decMeta = const VerificationMeta('dec');
  @override
  late final GeneratedColumn<double> dec = GeneratedColumn<double>(
    'dec',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conMeta = const VerificationMeta('con');
  @override
  late final GeneratedColumn<String> con = GeneratedColumn<String>(
    'con',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _majMeta = const VerificationMeta('maj');
  @override
  late final GeneratedColumn<double> maj = GeneratedColumn<double>(
    'maj',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _minMeta = const VerificationMeta('min');
  @override
  late final GeneratedColumn<double> min = GeneratedColumn<double>(
    'min',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paMeta = const VerificationMeta('pa');
  @override
  late final GeneratedColumn<double> pa = GeneratedColumn<double>(
    'pa',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _vmagMeta = const VerificationMeta('vmag');
  @override
  late final GeneratedColumn<double> vmag = GeneratedColumn<double>(
    'vmag',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bmagMeta = const VerificationMeta('bmag');
  @override
  late final GeneratedColumn<double> bmag = GeneratedColumn<double>(
    'bmag',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sbMeta = const VerificationMeta('sb');
  @override
  late final GeneratedColumn<double> sb = GeneratedColumn<double>(
    'sb',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hubbleMeta = const VerificationMeta('hubble');
  @override
  late final GeneratedColumn<String> hubble = GeneratedColumn<String>(
    'hubble',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>?, String> names =
      GeneratedColumn<String>(
        'names',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<List<String>?>($DsoTable.$converternamesn);
  static const VerificationMeta _zhMeta = const VerificationMeta('zh');
  @override
  late final GeneratedColumn<String> zh = GeneratedColumn<String>(
    'zh',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>?, String> zhAlt =
      GeneratedColumn<String>(
        'zh_alt',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<List<String>?>($DsoTable.$converterzhAltn);
  static const VerificationMeta _zhDraftMeta = const VerificationMeta(
    'zhDraft',
  );
  @override
  late final GeneratedColumn<bool> zhDraft = GeneratedColumn<bool>(
    'zh_draft',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("zh_draft" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    des,
    messier,
    caldwell,
    type,
    ra,
    dec,
    con,
    maj,
    min,
    pa,
    vmag,
    bmag,
    sb,
    hubble,
    names,
    zh,
    zhAlt,
    zhDraft,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dso';
  @override
  VerificationContext validateIntegrity(
    Insertable<DsoRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('des')) {
      context.handle(
        _desMeta,
        des.isAcceptableOrUnknown(data['des']!, _desMeta),
      );
    } else if (isInserting) {
      context.missing(_desMeta);
    }
    if (data.containsKey('messier')) {
      context.handle(
        _messierMeta,
        messier.isAcceptableOrUnknown(data['messier']!, _messierMeta),
      );
    }
    if (data.containsKey('caldwell')) {
      context.handle(
        _caldwellMeta,
        caldwell.isAcceptableOrUnknown(data['caldwell']!, _caldwellMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('ra')) {
      context.handle(_raMeta, ra.isAcceptableOrUnknown(data['ra']!, _raMeta));
    } else if (isInserting) {
      context.missing(_raMeta);
    }
    if (data.containsKey('dec')) {
      context.handle(
        _decMeta,
        dec.isAcceptableOrUnknown(data['dec']!, _decMeta),
      );
    } else if (isInserting) {
      context.missing(_decMeta);
    }
    if (data.containsKey('con')) {
      context.handle(
        _conMeta,
        con.isAcceptableOrUnknown(data['con']!, _conMeta),
      );
    } else if (isInserting) {
      context.missing(_conMeta);
    }
    if (data.containsKey('maj')) {
      context.handle(
        _majMeta,
        maj.isAcceptableOrUnknown(data['maj']!, _majMeta),
      );
    }
    if (data.containsKey('min')) {
      context.handle(
        _minMeta,
        min.isAcceptableOrUnknown(data['min']!, _minMeta),
      );
    }
    if (data.containsKey('pa')) {
      context.handle(_paMeta, pa.isAcceptableOrUnknown(data['pa']!, _paMeta));
    }
    if (data.containsKey('vmag')) {
      context.handle(
        _vmagMeta,
        vmag.isAcceptableOrUnknown(data['vmag']!, _vmagMeta),
      );
    }
    if (data.containsKey('bmag')) {
      context.handle(
        _bmagMeta,
        bmag.isAcceptableOrUnknown(data['bmag']!, _bmagMeta),
      );
    }
    if (data.containsKey('sb')) {
      context.handle(_sbMeta, sb.isAcceptableOrUnknown(data['sb']!, _sbMeta));
    }
    if (data.containsKey('hubble')) {
      context.handle(
        _hubbleMeta,
        hubble.isAcceptableOrUnknown(data['hubble']!, _hubbleMeta),
      );
    }
    if (data.containsKey('zh')) {
      context.handle(_zhMeta, zh.isAcceptableOrUnknown(data['zh']!, _zhMeta));
    }
    if (data.containsKey('zh_draft')) {
      context.handle(
        _zhDraftMeta,
        zhDraft.isAcceptableOrUnknown(data['zh_draft']!, _zhDraftMeta),
      );
    } else if (isInserting) {
      context.missing(_zhDraftMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DsoRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DsoRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      des: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}des'],
      )!,
      messier: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}messier'],
      ),
      caldwell: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}caldwell'],
      ),
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      ra: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}ra'],
      )!,
      dec: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}dec'],
      )!,
      con: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}con'],
      )!,
      maj: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}maj'],
      ),
      min: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}min'],
      ),
      pa: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}pa'],
      ),
      vmag: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}vmag'],
      ),
      bmag: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}bmag'],
      ),
      sb: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sb'],
      ),
      hubble: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hubble'],
      ),
      names: $DsoTable.$converternamesn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}names'],
        ),
      ),
      zh: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}zh'],
      ),
      zhAlt: $DsoTable.$converterzhAltn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}zh_alt'],
        ),
      ),
      zhDraft: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}zh_draft'],
      )!,
    );
  }

  @override
  $DsoTable createAlias(String alias) {
    return $DsoTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $converternames =
      const StringListConverter();
  static TypeConverter<List<String>?, String?> $converternamesn =
      NullAwareTypeConverter.wrap($converternames);
  static TypeConverter<List<String>, String> $converterzhAlt =
      const StringListConverter();
  static TypeConverter<List<String>?, String?> $converterzhAltn =
      NullAwareTypeConverter.wrap($converterzhAlt);
}

class DsoRow extends DataClass implements Insertable<DsoRow> {
  /// OpenNGC name, e.g. `NGC0224`.
  final String id;

  /// Display designation, e.g. `NGC 224`.
  final String des;
  final int? messier;
  final int? caldwell;

  /// OpenNGC object type code (`G`, `OCl`, `GCl`, `PN`, `HII`, ...).
  final String type;

  /// J2000 right ascension, degrees.
  final double ra;

  /// J2000 declination, degrees.
  final double dec;
  final String con;

  /// Major / minor axis, arcminutes.
  final double? maj;
  final double? min;

  /// Position angle, degrees.
  final double? pa;
  final double? vmag;
  final double? bmag;

  /// Surface brightness as given by OpenNGC (B band), mag/arcsec².
  final double? sb;
  final String? hubble;
  final List<String>? names;
  final String? zh;
  final List<String>? zhAlt;

  /// True while the Chinese name still awaits human proofreading.
  final bool zhDraft;
  const DsoRow({
    required this.id,
    required this.des,
    this.messier,
    this.caldwell,
    required this.type,
    required this.ra,
    required this.dec,
    required this.con,
    this.maj,
    this.min,
    this.pa,
    this.vmag,
    this.bmag,
    this.sb,
    this.hubble,
    this.names,
    this.zh,
    this.zhAlt,
    required this.zhDraft,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['des'] = Variable<String>(des);
    if (!nullToAbsent || messier != null) {
      map['messier'] = Variable<int>(messier);
    }
    if (!nullToAbsent || caldwell != null) {
      map['caldwell'] = Variable<int>(caldwell);
    }
    map['type'] = Variable<String>(type);
    map['ra'] = Variable<double>(ra);
    map['dec'] = Variable<double>(dec);
    map['con'] = Variable<String>(con);
    if (!nullToAbsent || maj != null) {
      map['maj'] = Variable<double>(maj);
    }
    if (!nullToAbsent || min != null) {
      map['min'] = Variable<double>(min);
    }
    if (!nullToAbsent || pa != null) {
      map['pa'] = Variable<double>(pa);
    }
    if (!nullToAbsent || vmag != null) {
      map['vmag'] = Variable<double>(vmag);
    }
    if (!nullToAbsent || bmag != null) {
      map['bmag'] = Variable<double>(bmag);
    }
    if (!nullToAbsent || sb != null) {
      map['sb'] = Variable<double>(sb);
    }
    if (!nullToAbsent || hubble != null) {
      map['hubble'] = Variable<String>(hubble);
    }
    if (!nullToAbsent || names != null) {
      map['names'] = Variable<String>($DsoTable.$converternamesn.toSql(names));
    }
    if (!nullToAbsent || zh != null) {
      map['zh'] = Variable<String>(zh);
    }
    if (!nullToAbsent || zhAlt != null) {
      map['zh_alt'] = Variable<String>($DsoTable.$converterzhAltn.toSql(zhAlt));
    }
    map['zh_draft'] = Variable<bool>(zhDraft);
    return map;
  }

  DsoCompanion toCompanion(bool nullToAbsent) {
    return DsoCompanion(
      id: Value(id),
      des: Value(des),
      messier: messier == null && nullToAbsent
          ? const Value.absent()
          : Value(messier),
      caldwell: caldwell == null && nullToAbsent
          ? const Value.absent()
          : Value(caldwell),
      type: Value(type),
      ra: Value(ra),
      dec: Value(dec),
      con: Value(con),
      maj: maj == null && nullToAbsent ? const Value.absent() : Value(maj),
      min: min == null && nullToAbsent ? const Value.absent() : Value(min),
      pa: pa == null && nullToAbsent ? const Value.absent() : Value(pa),
      vmag: vmag == null && nullToAbsent ? const Value.absent() : Value(vmag),
      bmag: bmag == null && nullToAbsent ? const Value.absent() : Value(bmag),
      sb: sb == null && nullToAbsent ? const Value.absent() : Value(sb),
      hubble: hubble == null && nullToAbsent
          ? const Value.absent()
          : Value(hubble),
      names: names == null && nullToAbsent
          ? const Value.absent()
          : Value(names),
      zh: zh == null && nullToAbsent ? const Value.absent() : Value(zh),
      zhAlt: zhAlt == null && nullToAbsent
          ? const Value.absent()
          : Value(zhAlt),
      zhDraft: Value(zhDraft),
    );
  }

  factory DsoRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DsoRow(
      id: serializer.fromJson<String>(json['id']),
      des: serializer.fromJson<String>(json['des']),
      messier: serializer.fromJson<int?>(json['messier']),
      caldwell: serializer.fromJson<int?>(json['caldwell']),
      type: serializer.fromJson<String>(json['type']),
      ra: serializer.fromJson<double>(json['ra']),
      dec: serializer.fromJson<double>(json['dec']),
      con: serializer.fromJson<String>(json['con']),
      maj: serializer.fromJson<double?>(json['maj']),
      min: serializer.fromJson<double?>(json['min']),
      pa: serializer.fromJson<double?>(json['pa']),
      vmag: serializer.fromJson<double?>(json['vmag']),
      bmag: serializer.fromJson<double?>(json['bmag']),
      sb: serializer.fromJson<double?>(json['sb']),
      hubble: serializer.fromJson<String?>(json['hubble']),
      names: serializer.fromJson<List<String>?>(json['names']),
      zh: serializer.fromJson<String?>(json['zh']),
      zhAlt: serializer.fromJson<List<String>?>(json['zhAlt']),
      zhDraft: serializer.fromJson<bool>(json['zhDraft']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'des': serializer.toJson<String>(des),
      'messier': serializer.toJson<int?>(messier),
      'caldwell': serializer.toJson<int?>(caldwell),
      'type': serializer.toJson<String>(type),
      'ra': serializer.toJson<double>(ra),
      'dec': serializer.toJson<double>(dec),
      'con': serializer.toJson<String>(con),
      'maj': serializer.toJson<double?>(maj),
      'min': serializer.toJson<double?>(min),
      'pa': serializer.toJson<double?>(pa),
      'vmag': serializer.toJson<double?>(vmag),
      'bmag': serializer.toJson<double?>(bmag),
      'sb': serializer.toJson<double?>(sb),
      'hubble': serializer.toJson<String?>(hubble),
      'names': serializer.toJson<List<String>?>(names),
      'zh': serializer.toJson<String?>(zh),
      'zhAlt': serializer.toJson<List<String>?>(zhAlt),
      'zhDraft': serializer.toJson<bool>(zhDraft),
    };
  }

  DsoRow copyWith({
    String? id,
    String? des,
    Value<int?> messier = const Value.absent(),
    Value<int?> caldwell = const Value.absent(),
    String? type,
    double? ra,
    double? dec,
    String? con,
    Value<double?> maj = const Value.absent(),
    Value<double?> min = const Value.absent(),
    Value<double?> pa = const Value.absent(),
    Value<double?> vmag = const Value.absent(),
    Value<double?> bmag = const Value.absent(),
    Value<double?> sb = const Value.absent(),
    Value<String?> hubble = const Value.absent(),
    Value<List<String>?> names = const Value.absent(),
    Value<String?> zh = const Value.absent(),
    Value<List<String>?> zhAlt = const Value.absent(),
    bool? zhDraft,
  }) => DsoRow(
    id: id ?? this.id,
    des: des ?? this.des,
    messier: messier.present ? messier.value : this.messier,
    caldwell: caldwell.present ? caldwell.value : this.caldwell,
    type: type ?? this.type,
    ra: ra ?? this.ra,
    dec: dec ?? this.dec,
    con: con ?? this.con,
    maj: maj.present ? maj.value : this.maj,
    min: min.present ? min.value : this.min,
    pa: pa.present ? pa.value : this.pa,
    vmag: vmag.present ? vmag.value : this.vmag,
    bmag: bmag.present ? bmag.value : this.bmag,
    sb: sb.present ? sb.value : this.sb,
    hubble: hubble.present ? hubble.value : this.hubble,
    names: names.present ? names.value : this.names,
    zh: zh.present ? zh.value : this.zh,
    zhAlt: zhAlt.present ? zhAlt.value : this.zhAlt,
    zhDraft: zhDraft ?? this.zhDraft,
  );
  DsoRow copyWithCompanion(DsoCompanion data) {
    return DsoRow(
      id: data.id.present ? data.id.value : this.id,
      des: data.des.present ? data.des.value : this.des,
      messier: data.messier.present ? data.messier.value : this.messier,
      caldwell: data.caldwell.present ? data.caldwell.value : this.caldwell,
      type: data.type.present ? data.type.value : this.type,
      ra: data.ra.present ? data.ra.value : this.ra,
      dec: data.dec.present ? data.dec.value : this.dec,
      con: data.con.present ? data.con.value : this.con,
      maj: data.maj.present ? data.maj.value : this.maj,
      min: data.min.present ? data.min.value : this.min,
      pa: data.pa.present ? data.pa.value : this.pa,
      vmag: data.vmag.present ? data.vmag.value : this.vmag,
      bmag: data.bmag.present ? data.bmag.value : this.bmag,
      sb: data.sb.present ? data.sb.value : this.sb,
      hubble: data.hubble.present ? data.hubble.value : this.hubble,
      names: data.names.present ? data.names.value : this.names,
      zh: data.zh.present ? data.zh.value : this.zh,
      zhAlt: data.zhAlt.present ? data.zhAlt.value : this.zhAlt,
      zhDraft: data.zhDraft.present ? data.zhDraft.value : this.zhDraft,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DsoRow(')
          ..write('id: $id, ')
          ..write('des: $des, ')
          ..write('messier: $messier, ')
          ..write('caldwell: $caldwell, ')
          ..write('type: $type, ')
          ..write('ra: $ra, ')
          ..write('dec: $dec, ')
          ..write('con: $con, ')
          ..write('maj: $maj, ')
          ..write('min: $min, ')
          ..write('pa: $pa, ')
          ..write('vmag: $vmag, ')
          ..write('bmag: $bmag, ')
          ..write('sb: $sb, ')
          ..write('hubble: $hubble, ')
          ..write('names: $names, ')
          ..write('zh: $zh, ')
          ..write('zhAlt: $zhAlt, ')
          ..write('zhDraft: $zhDraft')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    des,
    messier,
    caldwell,
    type,
    ra,
    dec,
    con,
    maj,
    min,
    pa,
    vmag,
    bmag,
    sb,
    hubble,
    names,
    zh,
    zhAlt,
    zhDraft,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DsoRow &&
          other.id == this.id &&
          other.des == this.des &&
          other.messier == this.messier &&
          other.caldwell == this.caldwell &&
          other.type == this.type &&
          other.ra == this.ra &&
          other.dec == this.dec &&
          other.con == this.con &&
          other.maj == this.maj &&
          other.min == this.min &&
          other.pa == this.pa &&
          other.vmag == this.vmag &&
          other.bmag == this.bmag &&
          other.sb == this.sb &&
          other.hubble == this.hubble &&
          other.names == this.names &&
          other.zh == this.zh &&
          other.zhAlt == this.zhAlt &&
          other.zhDraft == this.zhDraft);
}

class DsoCompanion extends UpdateCompanion<DsoRow> {
  final Value<String> id;
  final Value<String> des;
  final Value<int?> messier;
  final Value<int?> caldwell;
  final Value<String> type;
  final Value<double> ra;
  final Value<double> dec;
  final Value<String> con;
  final Value<double?> maj;
  final Value<double?> min;
  final Value<double?> pa;
  final Value<double?> vmag;
  final Value<double?> bmag;
  final Value<double?> sb;
  final Value<String?> hubble;
  final Value<List<String>?> names;
  final Value<String?> zh;
  final Value<List<String>?> zhAlt;
  final Value<bool> zhDraft;
  final Value<int> rowid;
  const DsoCompanion({
    this.id = const Value.absent(),
    this.des = const Value.absent(),
    this.messier = const Value.absent(),
    this.caldwell = const Value.absent(),
    this.type = const Value.absent(),
    this.ra = const Value.absent(),
    this.dec = const Value.absent(),
    this.con = const Value.absent(),
    this.maj = const Value.absent(),
    this.min = const Value.absent(),
    this.pa = const Value.absent(),
    this.vmag = const Value.absent(),
    this.bmag = const Value.absent(),
    this.sb = const Value.absent(),
    this.hubble = const Value.absent(),
    this.names = const Value.absent(),
    this.zh = const Value.absent(),
    this.zhAlt = const Value.absent(),
    this.zhDraft = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DsoCompanion.insert({
    required String id,
    required String des,
    this.messier = const Value.absent(),
    this.caldwell = const Value.absent(),
    required String type,
    required double ra,
    required double dec,
    required String con,
    this.maj = const Value.absent(),
    this.min = const Value.absent(),
    this.pa = const Value.absent(),
    this.vmag = const Value.absent(),
    this.bmag = const Value.absent(),
    this.sb = const Value.absent(),
    this.hubble = const Value.absent(),
    this.names = const Value.absent(),
    this.zh = const Value.absent(),
    this.zhAlt = const Value.absent(),
    required bool zhDraft,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       des = Value(des),
       type = Value(type),
       ra = Value(ra),
       dec = Value(dec),
       con = Value(con),
       zhDraft = Value(zhDraft);
  static Insertable<DsoRow> custom({
    Expression<String>? id,
    Expression<String>? des,
    Expression<int>? messier,
    Expression<int>? caldwell,
    Expression<String>? type,
    Expression<double>? ra,
    Expression<double>? dec,
    Expression<String>? con,
    Expression<double>? maj,
    Expression<double>? min,
    Expression<double>? pa,
    Expression<double>? vmag,
    Expression<double>? bmag,
    Expression<double>? sb,
    Expression<String>? hubble,
    Expression<String>? names,
    Expression<String>? zh,
    Expression<String>? zhAlt,
    Expression<bool>? zhDraft,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (des != null) 'des': des,
      if (messier != null) 'messier': messier,
      if (caldwell != null) 'caldwell': caldwell,
      if (type != null) 'type': type,
      if (ra != null) 'ra': ra,
      if (dec != null) 'dec': dec,
      if (con != null) 'con': con,
      if (maj != null) 'maj': maj,
      if (min != null) 'min': min,
      if (pa != null) 'pa': pa,
      if (vmag != null) 'vmag': vmag,
      if (bmag != null) 'bmag': bmag,
      if (sb != null) 'sb': sb,
      if (hubble != null) 'hubble': hubble,
      if (names != null) 'names': names,
      if (zh != null) 'zh': zh,
      if (zhAlt != null) 'zh_alt': zhAlt,
      if (zhDraft != null) 'zh_draft': zhDraft,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DsoCompanion copyWith({
    Value<String>? id,
    Value<String>? des,
    Value<int?>? messier,
    Value<int?>? caldwell,
    Value<String>? type,
    Value<double>? ra,
    Value<double>? dec,
    Value<String>? con,
    Value<double?>? maj,
    Value<double?>? min,
    Value<double?>? pa,
    Value<double?>? vmag,
    Value<double?>? bmag,
    Value<double?>? sb,
    Value<String?>? hubble,
    Value<List<String>?>? names,
    Value<String?>? zh,
    Value<List<String>?>? zhAlt,
    Value<bool>? zhDraft,
    Value<int>? rowid,
  }) {
    return DsoCompanion(
      id: id ?? this.id,
      des: des ?? this.des,
      messier: messier ?? this.messier,
      caldwell: caldwell ?? this.caldwell,
      type: type ?? this.type,
      ra: ra ?? this.ra,
      dec: dec ?? this.dec,
      con: con ?? this.con,
      maj: maj ?? this.maj,
      min: min ?? this.min,
      pa: pa ?? this.pa,
      vmag: vmag ?? this.vmag,
      bmag: bmag ?? this.bmag,
      sb: sb ?? this.sb,
      hubble: hubble ?? this.hubble,
      names: names ?? this.names,
      zh: zh ?? this.zh,
      zhAlt: zhAlt ?? this.zhAlt,
      zhDraft: zhDraft ?? this.zhDraft,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (des.present) {
      map['des'] = Variable<String>(des.value);
    }
    if (messier.present) {
      map['messier'] = Variable<int>(messier.value);
    }
    if (caldwell.present) {
      map['caldwell'] = Variable<int>(caldwell.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (ra.present) {
      map['ra'] = Variable<double>(ra.value);
    }
    if (dec.present) {
      map['dec'] = Variable<double>(dec.value);
    }
    if (con.present) {
      map['con'] = Variable<String>(con.value);
    }
    if (maj.present) {
      map['maj'] = Variable<double>(maj.value);
    }
    if (min.present) {
      map['min'] = Variable<double>(min.value);
    }
    if (pa.present) {
      map['pa'] = Variable<double>(pa.value);
    }
    if (vmag.present) {
      map['vmag'] = Variable<double>(vmag.value);
    }
    if (bmag.present) {
      map['bmag'] = Variable<double>(bmag.value);
    }
    if (sb.present) {
      map['sb'] = Variable<double>(sb.value);
    }
    if (hubble.present) {
      map['hubble'] = Variable<String>(hubble.value);
    }
    if (names.present) {
      map['names'] = Variable<String>(
        $DsoTable.$converternamesn.toSql(names.value),
      );
    }
    if (zh.present) {
      map['zh'] = Variable<String>(zh.value);
    }
    if (zhAlt.present) {
      map['zh_alt'] = Variable<String>(
        $DsoTable.$converterzhAltn.toSql(zhAlt.value),
      );
    }
    if (zhDraft.present) {
      map['zh_draft'] = Variable<bool>(zhDraft.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DsoCompanion(')
          ..write('id: $id, ')
          ..write('des: $des, ')
          ..write('messier: $messier, ')
          ..write('caldwell: $caldwell, ')
          ..write('type: $type, ')
          ..write('ra: $ra, ')
          ..write('dec: $dec, ')
          ..write('con: $con, ')
          ..write('maj: $maj, ')
          ..write('min: $min, ')
          ..write('pa: $pa, ')
          ..write('vmag: $vmag, ')
          ..write('bmag: $bmag, ')
          ..write('sb: $sb, ')
          ..write('hubble: $hubble, ')
          ..write('names: $names, ')
          ..write('zh: $zh, ')
          ..write('zhAlt: $zhAlt, ')
          ..write('zhDraft: $zhDraft, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StarTable extends Star with TableInfo<$StarTable, StarRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StarTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hipMeta = const VerificationMeta('hip');
  @override
  late final GeneratedColumn<int> hip = GeneratedColumn<int>(
    'hip',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hrMeta = const VerificationMeta('hr');
  @override
  late final GeneratedColumn<int> hr = GeneratedColumn<int>(
    'hr',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hdMeta = const VerificationMeta('hd');
  @override
  late final GeneratedColumn<int> hd = GeneratedColumn<int>(
    'hd',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bayerMeta = const VerificationMeta('bayer');
  @override
  late final GeneratedColumn<String> bayer = GeneratedColumn<String>(
    'bayer',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _flamMeta = const VerificationMeta('flam');
  @override
  late final GeneratedColumn<int> flam = GeneratedColumn<int>(
    'flam',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _conMeta = const VerificationMeta('con');
  @override
  late final GeneratedColumn<String> con = GeneratedColumn<String>(
    'con',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _raMeta = const VerificationMeta('ra');
  @override
  late final GeneratedColumn<double> ra = GeneratedColumn<double>(
    'ra',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _decMeta = const VerificationMeta('dec');
  @override
  late final GeneratedColumn<double> dec = GeneratedColumn<double>(
    'dec',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _magMeta = const VerificationMeta('mag');
  @override
  late final GeneratedColumn<double> mag = GeneratedColumn<double>(
    'mag',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _spMeta = const VerificationMeta('sp');
  @override
  late final GeneratedColumn<String> sp = GeneratedColumn<String>(
    'sp',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bvMeta = const VerificationMeta('bv');
  @override
  late final GeneratedColumn<double> bv = GeneratedColumn<double>(
    'bv',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pmraMeta = const VerificationMeta('pmra');
  @override
  late final GeneratedColumn<double> pmra = GeneratedColumn<double>(
    'pmra',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pmdecMeta = const VerificationMeta('pmdec');
  @override
  late final GeneratedColumn<double> pmdec = GeneratedColumn<double>(
    'pmdec',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _variableMeta = const VerificationMeta(
    'variable',
  );
  @override
  late final GeneratedColumn<String> variable = GeneratedColumn<String>(
    'var',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _zhMeta = const VerificationMeta('zh');
  @override
  late final GeneratedColumn<String> zh = GeneratedColumn<String>(
    'zh',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>?, String> zhAlt =
      GeneratedColumn<String>(
        'zh_alt',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<List<String>?>($StarTable.$converterzhAltn);
  static const VerificationMeta _zhDraftMeta = const VerificationMeta(
    'zhDraft',
  );
  @override
  late final GeneratedColumn<bool> zhDraft = GeneratedColumn<bool>(
    'zh_draft',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("zh_draft" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hip,
    hr,
    hd,
    name,
    bayer,
    flam,
    con,
    ra,
    dec,
    mag,
    sp,
    bv,
    pmra,
    pmdec,
    variable,
    zh,
    zhAlt,
    zhDraft,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'star';
  @override
  VerificationContext validateIntegrity(
    Insertable<StarRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('hip')) {
      context.handle(
        _hipMeta,
        hip.isAcceptableOrUnknown(data['hip']!, _hipMeta),
      );
    }
    if (data.containsKey('hr')) {
      context.handle(_hrMeta, hr.isAcceptableOrUnknown(data['hr']!, _hrMeta));
    }
    if (data.containsKey('hd')) {
      context.handle(_hdMeta, hd.isAcceptableOrUnknown(data['hd']!, _hdMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('bayer')) {
      context.handle(
        _bayerMeta,
        bayer.isAcceptableOrUnknown(data['bayer']!, _bayerMeta),
      );
    }
    if (data.containsKey('flam')) {
      context.handle(
        _flamMeta,
        flam.isAcceptableOrUnknown(data['flam']!, _flamMeta),
      );
    }
    if (data.containsKey('con')) {
      context.handle(
        _conMeta,
        con.isAcceptableOrUnknown(data['con']!, _conMeta),
      );
    }
    if (data.containsKey('ra')) {
      context.handle(_raMeta, ra.isAcceptableOrUnknown(data['ra']!, _raMeta));
    } else if (isInserting) {
      context.missing(_raMeta);
    }
    if (data.containsKey('dec')) {
      context.handle(
        _decMeta,
        dec.isAcceptableOrUnknown(data['dec']!, _decMeta),
      );
    } else if (isInserting) {
      context.missing(_decMeta);
    }
    if (data.containsKey('mag')) {
      context.handle(
        _magMeta,
        mag.isAcceptableOrUnknown(data['mag']!, _magMeta),
      );
    } else if (isInserting) {
      context.missing(_magMeta);
    }
    if (data.containsKey('sp')) {
      context.handle(_spMeta, sp.isAcceptableOrUnknown(data['sp']!, _spMeta));
    }
    if (data.containsKey('bv')) {
      context.handle(_bvMeta, bv.isAcceptableOrUnknown(data['bv']!, _bvMeta));
    }
    if (data.containsKey('pmra')) {
      context.handle(
        _pmraMeta,
        pmra.isAcceptableOrUnknown(data['pmra']!, _pmraMeta),
      );
    }
    if (data.containsKey('pmdec')) {
      context.handle(
        _pmdecMeta,
        pmdec.isAcceptableOrUnknown(data['pmdec']!, _pmdecMeta),
      );
    }
    if (data.containsKey('var')) {
      context.handle(
        _variableMeta,
        variable.isAcceptableOrUnknown(data['var']!, _variableMeta),
      );
    }
    if (data.containsKey('zh')) {
      context.handle(_zhMeta, zh.isAcceptableOrUnknown(data['zh']!, _zhMeta));
    }
    if (data.containsKey('zh_draft')) {
      context.handle(
        _zhDraftMeta,
        zhDraft.isAcceptableOrUnknown(data['zh_draft']!, _zhDraftMeta),
      );
    } else if (isInserting) {
      context.missing(_zhDraftMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StarRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StarRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      hip: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hip'],
      ),
      hr: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hr'],
      ),
      hd: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hd'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      bayer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bayer'],
      ),
      flam: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}flam'],
      ),
      con: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}con'],
      ),
      ra: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}ra'],
      )!,
      dec: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}dec'],
      )!,
      mag: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}mag'],
      )!,
      sp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sp'],
      ),
      bv: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}bv'],
      ),
      pmra: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}pmra'],
      ),
      pmdec: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}pmdec'],
      ),
      variable: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}var'],
      ),
      zh: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}zh'],
      ),
      zhAlt: $StarTable.$converterzhAltn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}zh_alt'],
        ),
      ),
      zhDraft: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}zh_draft'],
      )!,
    );
  }

  @override
  $StarTable createAlias(String alias) {
    return $StarTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $converterzhAlt =
      const StringListConverter();
  static TypeConverter<List<String>?, String?> $converterzhAltn =
      NullAwareTypeConverter.wrap($converterzhAlt);
}

class StarRow extends DataClass implements Insertable<StarRow> {
  /// HYG id.
  final int id;
  final int? hip;
  final int? hr;
  final int? hd;
  final String? name;
  final String? bayer;
  final int? flam;
  final String? con;

  /// J2000 right ascension, degrees.
  final double ra;

  /// J2000 declination, degrees.
  final double dec;

  /// Visual magnitude.
  final double mag;

  /// Spectral type as given by HYG, e.g. `A0m...`.
  final String? sp;

  /// B−V colour index.
  final double? bv;

  /// Proper motion, mas/yr.
  final double? pmra;
  final double? pmdec;

  /// Variable star designation (`var` is reserved in Dart).
  final String? variable;
  final String? zh;
  final List<String>? zhAlt;
  final bool zhDraft;
  const StarRow({
    required this.id,
    this.hip,
    this.hr,
    this.hd,
    this.name,
    this.bayer,
    this.flam,
    this.con,
    required this.ra,
    required this.dec,
    required this.mag,
    this.sp,
    this.bv,
    this.pmra,
    this.pmdec,
    this.variable,
    this.zh,
    this.zhAlt,
    required this.zhDraft,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || hip != null) {
      map['hip'] = Variable<int>(hip);
    }
    if (!nullToAbsent || hr != null) {
      map['hr'] = Variable<int>(hr);
    }
    if (!nullToAbsent || hd != null) {
      map['hd'] = Variable<int>(hd);
    }
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    if (!nullToAbsent || bayer != null) {
      map['bayer'] = Variable<String>(bayer);
    }
    if (!nullToAbsent || flam != null) {
      map['flam'] = Variable<int>(flam);
    }
    if (!nullToAbsent || con != null) {
      map['con'] = Variable<String>(con);
    }
    map['ra'] = Variable<double>(ra);
    map['dec'] = Variable<double>(dec);
    map['mag'] = Variable<double>(mag);
    if (!nullToAbsent || sp != null) {
      map['sp'] = Variable<String>(sp);
    }
    if (!nullToAbsent || bv != null) {
      map['bv'] = Variable<double>(bv);
    }
    if (!nullToAbsent || pmra != null) {
      map['pmra'] = Variable<double>(pmra);
    }
    if (!nullToAbsent || pmdec != null) {
      map['pmdec'] = Variable<double>(pmdec);
    }
    if (!nullToAbsent || variable != null) {
      map['var'] = Variable<String>(variable);
    }
    if (!nullToAbsent || zh != null) {
      map['zh'] = Variable<String>(zh);
    }
    if (!nullToAbsent || zhAlt != null) {
      map['zh_alt'] = Variable<String>(
        $StarTable.$converterzhAltn.toSql(zhAlt),
      );
    }
    map['zh_draft'] = Variable<bool>(zhDraft);
    return map;
  }

  StarCompanion toCompanion(bool nullToAbsent) {
    return StarCompanion(
      id: Value(id),
      hip: hip == null && nullToAbsent ? const Value.absent() : Value(hip),
      hr: hr == null && nullToAbsent ? const Value.absent() : Value(hr),
      hd: hd == null && nullToAbsent ? const Value.absent() : Value(hd),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      bayer: bayer == null && nullToAbsent
          ? const Value.absent()
          : Value(bayer),
      flam: flam == null && nullToAbsent ? const Value.absent() : Value(flam),
      con: con == null && nullToAbsent ? const Value.absent() : Value(con),
      ra: Value(ra),
      dec: Value(dec),
      mag: Value(mag),
      sp: sp == null && nullToAbsent ? const Value.absent() : Value(sp),
      bv: bv == null && nullToAbsent ? const Value.absent() : Value(bv),
      pmra: pmra == null && nullToAbsent ? const Value.absent() : Value(pmra),
      pmdec: pmdec == null && nullToAbsent
          ? const Value.absent()
          : Value(pmdec),
      variable: variable == null && nullToAbsent
          ? const Value.absent()
          : Value(variable),
      zh: zh == null && nullToAbsent ? const Value.absent() : Value(zh),
      zhAlt: zhAlt == null && nullToAbsent
          ? const Value.absent()
          : Value(zhAlt),
      zhDraft: Value(zhDraft),
    );
  }

  factory StarRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StarRow(
      id: serializer.fromJson<int>(json['id']),
      hip: serializer.fromJson<int?>(json['hip']),
      hr: serializer.fromJson<int?>(json['hr']),
      hd: serializer.fromJson<int?>(json['hd']),
      name: serializer.fromJson<String?>(json['name']),
      bayer: serializer.fromJson<String?>(json['bayer']),
      flam: serializer.fromJson<int?>(json['flam']),
      con: serializer.fromJson<String?>(json['con']),
      ra: serializer.fromJson<double>(json['ra']),
      dec: serializer.fromJson<double>(json['dec']),
      mag: serializer.fromJson<double>(json['mag']),
      sp: serializer.fromJson<String?>(json['sp']),
      bv: serializer.fromJson<double?>(json['bv']),
      pmra: serializer.fromJson<double?>(json['pmra']),
      pmdec: serializer.fromJson<double?>(json['pmdec']),
      variable: serializer.fromJson<String?>(json['variable']),
      zh: serializer.fromJson<String?>(json['zh']),
      zhAlt: serializer.fromJson<List<String>?>(json['zhAlt']),
      zhDraft: serializer.fromJson<bool>(json['zhDraft']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'hip': serializer.toJson<int?>(hip),
      'hr': serializer.toJson<int?>(hr),
      'hd': serializer.toJson<int?>(hd),
      'name': serializer.toJson<String?>(name),
      'bayer': serializer.toJson<String?>(bayer),
      'flam': serializer.toJson<int?>(flam),
      'con': serializer.toJson<String?>(con),
      'ra': serializer.toJson<double>(ra),
      'dec': serializer.toJson<double>(dec),
      'mag': serializer.toJson<double>(mag),
      'sp': serializer.toJson<String?>(sp),
      'bv': serializer.toJson<double?>(bv),
      'pmra': serializer.toJson<double?>(pmra),
      'pmdec': serializer.toJson<double?>(pmdec),
      'variable': serializer.toJson<String?>(variable),
      'zh': serializer.toJson<String?>(zh),
      'zhAlt': serializer.toJson<List<String>?>(zhAlt),
      'zhDraft': serializer.toJson<bool>(zhDraft),
    };
  }

  StarRow copyWith({
    int? id,
    Value<int?> hip = const Value.absent(),
    Value<int?> hr = const Value.absent(),
    Value<int?> hd = const Value.absent(),
    Value<String?> name = const Value.absent(),
    Value<String?> bayer = const Value.absent(),
    Value<int?> flam = const Value.absent(),
    Value<String?> con = const Value.absent(),
    double? ra,
    double? dec,
    double? mag,
    Value<String?> sp = const Value.absent(),
    Value<double?> bv = const Value.absent(),
    Value<double?> pmra = const Value.absent(),
    Value<double?> pmdec = const Value.absent(),
    Value<String?> variable = const Value.absent(),
    Value<String?> zh = const Value.absent(),
    Value<List<String>?> zhAlt = const Value.absent(),
    bool? zhDraft,
  }) => StarRow(
    id: id ?? this.id,
    hip: hip.present ? hip.value : this.hip,
    hr: hr.present ? hr.value : this.hr,
    hd: hd.present ? hd.value : this.hd,
    name: name.present ? name.value : this.name,
    bayer: bayer.present ? bayer.value : this.bayer,
    flam: flam.present ? flam.value : this.flam,
    con: con.present ? con.value : this.con,
    ra: ra ?? this.ra,
    dec: dec ?? this.dec,
    mag: mag ?? this.mag,
    sp: sp.present ? sp.value : this.sp,
    bv: bv.present ? bv.value : this.bv,
    pmra: pmra.present ? pmra.value : this.pmra,
    pmdec: pmdec.present ? pmdec.value : this.pmdec,
    variable: variable.present ? variable.value : this.variable,
    zh: zh.present ? zh.value : this.zh,
    zhAlt: zhAlt.present ? zhAlt.value : this.zhAlt,
    zhDraft: zhDraft ?? this.zhDraft,
  );
  StarRow copyWithCompanion(StarCompanion data) {
    return StarRow(
      id: data.id.present ? data.id.value : this.id,
      hip: data.hip.present ? data.hip.value : this.hip,
      hr: data.hr.present ? data.hr.value : this.hr,
      hd: data.hd.present ? data.hd.value : this.hd,
      name: data.name.present ? data.name.value : this.name,
      bayer: data.bayer.present ? data.bayer.value : this.bayer,
      flam: data.flam.present ? data.flam.value : this.flam,
      con: data.con.present ? data.con.value : this.con,
      ra: data.ra.present ? data.ra.value : this.ra,
      dec: data.dec.present ? data.dec.value : this.dec,
      mag: data.mag.present ? data.mag.value : this.mag,
      sp: data.sp.present ? data.sp.value : this.sp,
      bv: data.bv.present ? data.bv.value : this.bv,
      pmra: data.pmra.present ? data.pmra.value : this.pmra,
      pmdec: data.pmdec.present ? data.pmdec.value : this.pmdec,
      variable: data.variable.present ? data.variable.value : this.variable,
      zh: data.zh.present ? data.zh.value : this.zh,
      zhAlt: data.zhAlt.present ? data.zhAlt.value : this.zhAlt,
      zhDraft: data.zhDraft.present ? data.zhDraft.value : this.zhDraft,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StarRow(')
          ..write('id: $id, ')
          ..write('hip: $hip, ')
          ..write('hr: $hr, ')
          ..write('hd: $hd, ')
          ..write('name: $name, ')
          ..write('bayer: $bayer, ')
          ..write('flam: $flam, ')
          ..write('con: $con, ')
          ..write('ra: $ra, ')
          ..write('dec: $dec, ')
          ..write('mag: $mag, ')
          ..write('sp: $sp, ')
          ..write('bv: $bv, ')
          ..write('pmra: $pmra, ')
          ..write('pmdec: $pmdec, ')
          ..write('variable: $variable, ')
          ..write('zh: $zh, ')
          ..write('zhAlt: $zhAlt, ')
          ..write('zhDraft: $zhDraft')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    hip,
    hr,
    hd,
    name,
    bayer,
    flam,
    con,
    ra,
    dec,
    mag,
    sp,
    bv,
    pmra,
    pmdec,
    variable,
    zh,
    zhAlt,
    zhDraft,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StarRow &&
          other.id == this.id &&
          other.hip == this.hip &&
          other.hr == this.hr &&
          other.hd == this.hd &&
          other.name == this.name &&
          other.bayer == this.bayer &&
          other.flam == this.flam &&
          other.con == this.con &&
          other.ra == this.ra &&
          other.dec == this.dec &&
          other.mag == this.mag &&
          other.sp == this.sp &&
          other.bv == this.bv &&
          other.pmra == this.pmra &&
          other.pmdec == this.pmdec &&
          other.variable == this.variable &&
          other.zh == this.zh &&
          other.zhAlt == this.zhAlt &&
          other.zhDraft == this.zhDraft);
}

class StarCompanion extends UpdateCompanion<StarRow> {
  final Value<int> id;
  final Value<int?> hip;
  final Value<int?> hr;
  final Value<int?> hd;
  final Value<String?> name;
  final Value<String?> bayer;
  final Value<int?> flam;
  final Value<String?> con;
  final Value<double> ra;
  final Value<double> dec;
  final Value<double> mag;
  final Value<String?> sp;
  final Value<double?> bv;
  final Value<double?> pmra;
  final Value<double?> pmdec;
  final Value<String?> variable;
  final Value<String?> zh;
  final Value<List<String>?> zhAlt;
  final Value<bool> zhDraft;
  const StarCompanion({
    this.id = const Value.absent(),
    this.hip = const Value.absent(),
    this.hr = const Value.absent(),
    this.hd = const Value.absent(),
    this.name = const Value.absent(),
    this.bayer = const Value.absent(),
    this.flam = const Value.absent(),
    this.con = const Value.absent(),
    this.ra = const Value.absent(),
    this.dec = const Value.absent(),
    this.mag = const Value.absent(),
    this.sp = const Value.absent(),
    this.bv = const Value.absent(),
    this.pmra = const Value.absent(),
    this.pmdec = const Value.absent(),
    this.variable = const Value.absent(),
    this.zh = const Value.absent(),
    this.zhAlt = const Value.absent(),
    this.zhDraft = const Value.absent(),
  });
  StarCompanion.insert({
    this.id = const Value.absent(),
    this.hip = const Value.absent(),
    this.hr = const Value.absent(),
    this.hd = const Value.absent(),
    this.name = const Value.absent(),
    this.bayer = const Value.absent(),
    this.flam = const Value.absent(),
    this.con = const Value.absent(),
    required double ra,
    required double dec,
    required double mag,
    this.sp = const Value.absent(),
    this.bv = const Value.absent(),
    this.pmra = const Value.absent(),
    this.pmdec = const Value.absent(),
    this.variable = const Value.absent(),
    this.zh = const Value.absent(),
    this.zhAlt = const Value.absent(),
    required bool zhDraft,
  }) : ra = Value(ra),
       dec = Value(dec),
       mag = Value(mag),
       zhDraft = Value(zhDraft);
  static Insertable<StarRow> custom({
    Expression<int>? id,
    Expression<int>? hip,
    Expression<int>? hr,
    Expression<int>? hd,
    Expression<String>? name,
    Expression<String>? bayer,
    Expression<int>? flam,
    Expression<String>? con,
    Expression<double>? ra,
    Expression<double>? dec,
    Expression<double>? mag,
    Expression<String>? sp,
    Expression<double>? bv,
    Expression<double>? pmra,
    Expression<double>? pmdec,
    Expression<String>? variable,
    Expression<String>? zh,
    Expression<String>? zhAlt,
    Expression<bool>? zhDraft,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hip != null) 'hip': hip,
      if (hr != null) 'hr': hr,
      if (hd != null) 'hd': hd,
      if (name != null) 'name': name,
      if (bayer != null) 'bayer': bayer,
      if (flam != null) 'flam': flam,
      if (con != null) 'con': con,
      if (ra != null) 'ra': ra,
      if (dec != null) 'dec': dec,
      if (mag != null) 'mag': mag,
      if (sp != null) 'sp': sp,
      if (bv != null) 'bv': bv,
      if (pmra != null) 'pmra': pmra,
      if (pmdec != null) 'pmdec': pmdec,
      if (variable != null) 'var': variable,
      if (zh != null) 'zh': zh,
      if (zhAlt != null) 'zh_alt': zhAlt,
      if (zhDraft != null) 'zh_draft': zhDraft,
    });
  }

  StarCompanion copyWith({
    Value<int>? id,
    Value<int?>? hip,
    Value<int?>? hr,
    Value<int?>? hd,
    Value<String?>? name,
    Value<String?>? bayer,
    Value<int?>? flam,
    Value<String?>? con,
    Value<double>? ra,
    Value<double>? dec,
    Value<double>? mag,
    Value<String?>? sp,
    Value<double?>? bv,
    Value<double?>? pmra,
    Value<double?>? pmdec,
    Value<String?>? variable,
    Value<String?>? zh,
    Value<List<String>?>? zhAlt,
    Value<bool>? zhDraft,
  }) {
    return StarCompanion(
      id: id ?? this.id,
      hip: hip ?? this.hip,
      hr: hr ?? this.hr,
      hd: hd ?? this.hd,
      name: name ?? this.name,
      bayer: bayer ?? this.bayer,
      flam: flam ?? this.flam,
      con: con ?? this.con,
      ra: ra ?? this.ra,
      dec: dec ?? this.dec,
      mag: mag ?? this.mag,
      sp: sp ?? this.sp,
      bv: bv ?? this.bv,
      pmra: pmra ?? this.pmra,
      pmdec: pmdec ?? this.pmdec,
      variable: variable ?? this.variable,
      zh: zh ?? this.zh,
      zhAlt: zhAlt ?? this.zhAlt,
      zhDraft: zhDraft ?? this.zhDraft,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (hip.present) {
      map['hip'] = Variable<int>(hip.value);
    }
    if (hr.present) {
      map['hr'] = Variable<int>(hr.value);
    }
    if (hd.present) {
      map['hd'] = Variable<int>(hd.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (bayer.present) {
      map['bayer'] = Variable<String>(bayer.value);
    }
    if (flam.present) {
      map['flam'] = Variable<int>(flam.value);
    }
    if (con.present) {
      map['con'] = Variable<String>(con.value);
    }
    if (ra.present) {
      map['ra'] = Variable<double>(ra.value);
    }
    if (dec.present) {
      map['dec'] = Variable<double>(dec.value);
    }
    if (mag.present) {
      map['mag'] = Variable<double>(mag.value);
    }
    if (sp.present) {
      map['sp'] = Variable<String>(sp.value);
    }
    if (bv.present) {
      map['bv'] = Variable<double>(bv.value);
    }
    if (pmra.present) {
      map['pmra'] = Variable<double>(pmra.value);
    }
    if (pmdec.present) {
      map['pmdec'] = Variable<double>(pmdec.value);
    }
    if (variable.present) {
      map['var'] = Variable<String>(variable.value);
    }
    if (zh.present) {
      map['zh'] = Variable<String>(zh.value);
    }
    if (zhAlt.present) {
      map['zh_alt'] = Variable<String>(
        $StarTable.$converterzhAltn.toSql(zhAlt.value),
      );
    }
    if (zhDraft.present) {
      map['zh_draft'] = Variable<bool>(zhDraft.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StarCompanion(')
          ..write('id: $id, ')
          ..write('hip: $hip, ')
          ..write('hr: $hr, ')
          ..write('hd: $hd, ')
          ..write('name: $name, ')
          ..write('bayer: $bayer, ')
          ..write('flam: $flam, ')
          ..write('con: $con, ')
          ..write('ra: $ra, ')
          ..write('dec: $dec, ')
          ..write('mag: $mag, ')
          ..write('sp: $sp, ')
          ..write('bv: $bv, ')
          ..write('pmra: $pmra, ')
          ..write('pmdec: $pmdec, ')
          ..write('variable: $variable, ')
          ..write('zh: $zh, ')
          ..write('zhAlt: $zhAlt, ')
          ..write('zhDraft: $zhDraft')
          ..write(')'))
        .toString();
  }
}

class $DoubleStarTable extends DoubleStar
    with TableInfo<$DoubleStarTable, DoubleStarRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DoubleStarTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wdsMeta = const VerificationMeta('wds');
  @override
  late final GeneratedColumn<String> wds = GeneratedColumn<String>(
    'wds',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _discMeta = const VerificationMeta('disc');
  @override
  late final GeneratedColumn<String> disc = GeneratedColumn<String>(
    'disc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _compMeta = const VerificationMeta('comp');
  @override
  late final GeneratedColumn<String> comp = GeneratedColumn<String>(
    'comp',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _raMeta = const VerificationMeta('ra');
  @override
  late final GeneratedColumn<double> ra = GeneratedColumn<double>(
    'ra',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _decMeta = const VerificationMeta('dec');
  @override
  late final GeneratedColumn<double> dec = GeneratedColumn<double>(
    'dec',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mag1Meta = const VerificationMeta('mag1');
  @override
  late final GeneratedColumn<double> mag1 = GeneratedColumn<double>(
    'mag1',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mag2Meta = const VerificationMeta('mag2');
  @override
  late final GeneratedColumn<double> mag2 = GeneratedColumn<double>(
    'mag2',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sepMeta = const VerificationMeta('sep');
  @override
  late final GeneratedColumn<double> sep = GeneratedColumn<double>(
    'sep',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paMeta = const VerificationMeta('pa');
  @override
  late final GeneratedColumn<double> pa = GeneratedColumn<double>(
    'pa',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _spMeta = const VerificationMeta('sp');
  @override
  late final GeneratedColumn<String> sp = GeneratedColumn<String>(
    'sp',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    wds,
    disc,
    comp,
    ra,
    dec,
    mag1,
    mag2,
    sep,
    pa,
    year,
    sp,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'double_star';
  @override
  VerificationContext validateIntegrity(
    Insertable<DoubleStarRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('wds')) {
      context.handle(
        _wdsMeta,
        wds.isAcceptableOrUnknown(data['wds']!, _wdsMeta),
      );
    } else if (isInserting) {
      context.missing(_wdsMeta);
    }
    if (data.containsKey('disc')) {
      context.handle(
        _discMeta,
        disc.isAcceptableOrUnknown(data['disc']!, _discMeta),
      );
    } else if (isInserting) {
      context.missing(_discMeta);
    }
    if (data.containsKey('comp')) {
      context.handle(
        _compMeta,
        comp.isAcceptableOrUnknown(data['comp']!, _compMeta),
      );
    }
    if (data.containsKey('ra')) {
      context.handle(_raMeta, ra.isAcceptableOrUnknown(data['ra']!, _raMeta));
    } else if (isInserting) {
      context.missing(_raMeta);
    }
    if (data.containsKey('dec')) {
      context.handle(
        _decMeta,
        dec.isAcceptableOrUnknown(data['dec']!, _decMeta),
      );
    } else if (isInserting) {
      context.missing(_decMeta);
    }
    if (data.containsKey('mag1')) {
      context.handle(
        _mag1Meta,
        mag1.isAcceptableOrUnknown(data['mag1']!, _mag1Meta),
      );
    } else if (isInserting) {
      context.missing(_mag1Meta);
    }
    if (data.containsKey('mag2')) {
      context.handle(
        _mag2Meta,
        mag2.isAcceptableOrUnknown(data['mag2']!, _mag2Meta),
      );
    } else if (isInserting) {
      context.missing(_mag2Meta);
    }
    if (data.containsKey('sep')) {
      context.handle(
        _sepMeta,
        sep.isAcceptableOrUnknown(data['sep']!, _sepMeta),
      );
    } else if (isInserting) {
      context.missing(_sepMeta);
    }
    if (data.containsKey('pa')) {
      context.handle(_paMeta, pa.isAcceptableOrUnknown(data['pa']!, _paMeta));
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    }
    if (data.containsKey('sp')) {
      context.handle(_spMeta, sp.isAcceptableOrUnknown(data['sp']!, _spMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DoubleStarRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DoubleStarRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      wds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}wds'],
      )!,
      disc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}disc'],
      )!,
      comp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comp'],
      ),
      ra: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}ra'],
      )!,
      dec: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}dec'],
      )!,
      mag1: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}mag1'],
      )!,
      mag2: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}mag2'],
      )!,
      sep: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sep'],
      )!,
      pa: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}pa'],
      ),
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      ),
      sp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sp'],
      ),
    );
  }

  @override
  $DoubleStarTable createAlias(String alias) {
    return $DoubleStarTable(attachedDatabase, alias);
  }
}

class DoubleStarRow extends DataClass implements Insertable<DoubleStarRow> {
  final String id;

  /// WDS coordinate designation, e.g. `19307+2758`.
  final String wds;

  /// Discoverer code, e.g. `STF 205`.
  final String disc;

  /// Component letters, e.g. `AB`; `null` for a simple pair.
  final String? comp;

  /// J2000 position of the primary, degrees.
  final double ra;
  final double dec;

  /// Magnitudes of the two components.
  final double mag1;
  final double mag2;

  /// Latest measured separation, arcseconds.
  final double sep;

  /// Latest measured position angle, degrees East of North.
  final double? pa;

  /// Year of that measurement.
  final int? year;
  final String? sp;
  const DoubleStarRow({
    required this.id,
    required this.wds,
    required this.disc,
    this.comp,
    required this.ra,
    required this.dec,
    required this.mag1,
    required this.mag2,
    required this.sep,
    this.pa,
    this.year,
    this.sp,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['wds'] = Variable<String>(wds);
    map['disc'] = Variable<String>(disc);
    if (!nullToAbsent || comp != null) {
      map['comp'] = Variable<String>(comp);
    }
    map['ra'] = Variable<double>(ra);
    map['dec'] = Variable<double>(dec);
    map['mag1'] = Variable<double>(mag1);
    map['mag2'] = Variable<double>(mag2);
    map['sep'] = Variable<double>(sep);
    if (!nullToAbsent || pa != null) {
      map['pa'] = Variable<double>(pa);
    }
    if (!nullToAbsent || year != null) {
      map['year'] = Variable<int>(year);
    }
    if (!nullToAbsent || sp != null) {
      map['sp'] = Variable<String>(sp);
    }
    return map;
  }

  DoubleStarCompanion toCompanion(bool nullToAbsent) {
    return DoubleStarCompanion(
      id: Value(id),
      wds: Value(wds),
      disc: Value(disc),
      comp: comp == null && nullToAbsent ? const Value.absent() : Value(comp),
      ra: Value(ra),
      dec: Value(dec),
      mag1: Value(mag1),
      mag2: Value(mag2),
      sep: Value(sep),
      pa: pa == null && nullToAbsent ? const Value.absent() : Value(pa),
      year: year == null && nullToAbsent ? const Value.absent() : Value(year),
      sp: sp == null && nullToAbsent ? const Value.absent() : Value(sp),
    );
  }

  factory DoubleStarRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DoubleStarRow(
      id: serializer.fromJson<String>(json['id']),
      wds: serializer.fromJson<String>(json['wds']),
      disc: serializer.fromJson<String>(json['disc']),
      comp: serializer.fromJson<String?>(json['comp']),
      ra: serializer.fromJson<double>(json['ra']),
      dec: serializer.fromJson<double>(json['dec']),
      mag1: serializer.fromJson<double>(json['mag1']),
      mag2: serializer.fromJson<double>(json['mag2']),
      sep: serializer.fromJson<double>(json['sep']),
      pa: serializer.fromJson<double?>(json['pa']),
      year: serializer.fromJson<int?>(json['year']),
      sp: serializer.fromJson<String?>(json['sp']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'wds': serializer.toJson<String>(wds),
      'disc': serializer.toJson<String>(disc),
      'comp': serializer.toJson<String?>(comp),
      'ra': serializer.toJson<double>(ra),
      'dec': serializer.toJson<double>(dec),
      'mag1': serializer.toJson<double>(mag1),
      'mag2': serializer.toJson<double>(mag2),
      'sep': serializer.toJson<double>(sep),
      'pa': serializer.toJson<double?>(pa),
      'year': serializer.toJson<int?>(year),
      'sp': serializer.toJson<String?>(sp),
    };
  }

  DoubleStarRow copyWith({
    String? id,
    String? wds,
    String? disc,
    Value<String?> comp = const Value.absent(),
    double? ra,
    double? dec,
    double? mag1,
    double? mag2,
    double? sep,
    Value<double?> pa = const Value.absent(),
    Value<int?> year = const Value.absent(),
    Value<String?> sp = const Value.absent(),
  }) => DoubleStarRow(
    id: id ?? this.id,
    wds: wds ?? this.wds,
    disc: disc ?? this.disc,
    comp: comp.present ? comp.value : this.comp,
    ra: ra ?? this.ra,
    dec: dec ?? this.dec,
    mag1: mag1 ?? this.mag1,
    mag2: mag2 ?? this.mag2,
    sep: sep ?? this.sep,
    pa: pa.present ? pa.value : this.pa,
    year: year.present ? year.value : this.year,
    sp: sp.present ? sp.value : this.sp,
  );
  DoubleStarRow copyWithCompanion(DoubleStarCompanion data) {
    return DoubleStarRow(
      id: data.id.present ? data.id.value : this.id,
      wds: data.wds.present ? data.wds.value : this.wds,
      disc: data.disc.present ? data.disc.value : this.disc,
      comp: data.comp.present ? data.comp.value : this.comp,
      ra: data.ra.present ? data.ra.value : this.ra,
      dec: data.dec.present ? data.dec.value : this.dec,
      mag1: data.mag1.present ? data.mag1.value : this.mag1,
      mag2: data.mag2.present ? data.mag2.value : this.mag2,
      sep: data.sep.present ? data.sep.value : this.sep,
      pa: data.pa.present ? data.pa.value : this.pa,
      year: data.year.present ? data.year.value : this.year,
      sp: data.sp.present ? data.sp.value : this.sp,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DoubleStarRow(')
          ..write('id: $id, ')
          ..write('wds: $wds, ')
          ..write('disc: $disc, ')
          ..write('comp: $comp, ')
          ..write('ra: $ra, ')
          ..write('dec: $dec, ')
          ..write('mag1: $mag1, ')
          ..write('mag2: $mag2, ')
          ..write('sep: $sep, ')
          ..write('pa: $pa, ')
          ..write('year: $year, ')
          ..write('sp: $sp')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, wds, disc, comp, ra, dec, mag1, mag2, sep, pa, year, sp);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DoubleStarRow &&
          other.id == this.id &&
          other.wds == this.wds &&
          other.disc == this.disc &&
          other.comp == this.comp &&
          other.ra == this.ra &&
          other.dec == this.dec &&
          other.mag1 == this.mag1 &&
          other.mag2 == this.mag2 &&
          other.sep == this.sep &&
          other.pa == this.pa &&
          other.year == this.year &&
          other.sp == this.sp);
}

class DoubleStarCompanion extends UpdateCompanion<DoubleStarRow> {
  final Value<String> id;
  final Value<String> wds;
  final Value<String> disc;
  final Value<String?> comp;
  final Value<double> ra;
  final Value<double> dec;
  final Value<double> mag1;
  final Value<double> mag2;
  final Value<double> sep;
  final Value<double?> pa;
  final Value<int?> year;
  final Value<String?> sp;
  final Value<int> rowid;
  const DoubleStarCompanion({
    this.id = const Value.absent(),
    this.wds = const Value.absent(),
    this.disc = const Value.absent(),
    this.comp = const Value.absent(),
    this.ra = const Value.absent(),
    this.dec = const Value.absent(),
    this.mag1 = const Value.absent(),
    this.mag2 = const Value.absent(),
    this.sep = const Value.absent(),
    this.pa = const Value.absent(),
    this.year = const Value.absent(),
    this.sp = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DoubleStarCompanion.insert({
    required String id,
    required String wds,
    required String disc,
    this.comp = const Value.absent(),
    required double ra,
    required double dec,
    required double mag1,
    required double mag2,
    required double sep,
    this.pa = const Value.absent(),
    this.year = const Value.absent(),
    this.sp = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       wds = Value(wds),
       disc = Value(disc),
       ra = Value(ra),
       dec = Value(dec),
       mag1 = Value(mag1),
       mag2 = Value(mag2),
       sep = Value(sep);
  static Insertable<DoubleStarRow> custom({
    Expression<String>? id,
    Expression<String>? wds,
    Expression<String>? disc,
    Expression<String>? comp,
    Expression<double>? ra,
    Expression<double>? dec,
    Expression<double>? mag1,
    Expression<double>? mag2,
    Expression<double>? sep,
    Expression<double>? pa,
    Expression<int>? year,
    Expression<String>? sp,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (wds != null) 'wds': wds,
      if (disc != null) 'disc': disc,
      if (comp != null) 'comp': comp,
      if (ra != null) 'ra': ra,
      if (dec != null) 'dec': dec,
      if (mag1 != null) 'mag1': mag1,
      if (mag2 != null) 'mag2': mag2,
      if (sep != null) 'sep': sep,
      if (pa != null) 'pa': pa,
      if (year != null) 'year': year,
      if (sp != null) 'sp': sp,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DoubleStarCompanion copyWith({
    Value<String>? id,
    Value<String>? wds,
    Value<String>? disc,
    Value<String?>? comp,
    Value<double>? ra,
    Value<double>? dec,
    Value<double>? mag1,
    Value<double>? mag2,
    Value<double>? sep,
    Value<double?>? pa,
    Value<int?>? year,
    Value<String?>? sp,
    Value<int>? rowid,
  }) {
    return DoubleStarCompanion(
      id: id ?? this.id,
      wds: wds ?? this.wds,
      disc: disc ?? this.disc,
      comp: comp ?? this.comp,
      ra: ra ?? this.ra,
      dec: dec ?? this.dec,
      mag1: mag1 ?? this.mag1,
      mag2: mag2 ?? this.mag2,
      sep: sep ?? this.sep,
      pa: pa ?? this.pa,
      year: year ?? this.year,
      sp: sp ?? this.sp,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (wds.present) {
      map['wds'] = Variable<String>(wds.value);
    }
    if (disc.present) {
      map['disc'] = Variable<String>(disc.value);
    }
    if (comp.present) {
      map['comp'] = Variable<String>(comp.value);
    }
    if (ra.present) {
      map['ra'] = Variable<double>(ra.value);
    }
    if (dec.present) {
      map['dec'] = Variable<double>(dec.value);
    }
    if (mag1.present) {
      map['mag1'] = Variable<double>(mag1.value);
    }
    if (mag2.present) {
      map['mag2'] = Variable<double>(mag2.value);
    }
    if (sep.present) {
      map['sep'] = Variable<double>(sep.value);
    }
    if (pa.present) {
      map['pa'] = Variable<double>(pa.value);
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (sp.present) {
      map['sp'] = Variable<String>(sp.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DoubleStarCompanion(')
          ..write('id: $id, ')
          ..write('wds: $wds, ')
          ..write('disc: $disc, ')
          ..write('comp: $comp, ')
          ..write('ra: $ra, ')
          ..write('dec: $dec, ')
          ..write('mag1: $mag1, ')
          ..write('mag2: $mag2, ')
          ..write('sep: $sep, ')
          ..write('pa: $pa, ')
          ..write('year: $year, ')
          ..write('sp: $sp, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VariableStarTable extends VariableStar
    with TableInfo<$VariableStarTable, VariableStarRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VariableStarTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _raMeta = const VerificationMeta('ra');
  @override
  late final GeneratedColumn<double> ra = GeneratedColumn<double>(
    'ra',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _decMeta = const VerificationMeta('dec');
  @override
  late final GeneratedColumn<double> dec = GeneratedColumn<double>(
    'dec',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _maxMagMeta = const VerificationMeta('maxMag');
  @override
  late final GeneratedColumn<double> maxMag = GeneratedColumn<double>(
    'max',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minMagMeta = const VerificationMeta('minMag');
  @override
  late final GeneratedColumn<double> minMag = GeneratedColumn<double>(
    'min',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _periodMeta = const VerificationMeta('period');
  @override
  late final GeneratedColumn<double> period = GeneratedColumn<double>(
    'period',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _epochMeta = const VerificationMeta('epoch');
  @override
  late final GeneratedColumn<double> epoch = GeneratedColumn<double>(
    'epoch',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _spMeta = const VerificationMeta('sp');
  @override
  late final GeneratedColumn<String> sp = GeneratedColumn<String>(
    'sp',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    type,
    ra,
    dec,
    maxMag,
    minMag,
    period,
    epoch,
    sp,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'variable_star';
  @override
  VerificationContext validateIntegrity(
    Insertable<VariableStarRow> instance, {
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
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('ra')) {
      context.handle(_raMeta, ra.isAcceptableOrUnknown(data['ra']!, _raMeta));
    } else if (isInserting) {
      context.missing(_raMeta);
    }
    if (data.containsKey('dec')) {
      context.handle(
        _decMeta,
        dec.isAcceptableOrUnknown(data['dec']!, _decMeta),
      );
    } else if (isInserting) {
      context.missing(_decMeta);
    }
    if (data.containsKey('max')) {
      context.handle(
        _maxMagMeta,
        maxMag.isAcceptableOrUnknown(data['max']!, _maxMagMeta),
      );
    } else if (isInserting) {
      context.missing(_maxMagMeta);
    }
    if (data.containsKey('min')) {
      context.handle(
        _minMagMeta,
        minMag.isAcceptableOrUnknown(data['min']!, _minMagMeta),
      );
    } else if (isInserting) {
      context.missing(_minMagMeta);
    }
    if (data.containsKey('period')) {
      context.handle(
        _periodMeta,
        period.isAcceptableOrUnknown(data['period']!, _periodMeta),
      );
    }
    if (data.containsKey('epoch')) {
      context.handle(
        _epochMeta,
        epoch.isAcceptableOrUnknown(data['epoch']!, _epochMeta),
      );
    }
    if (data.containsKey('sp')) {
      context.handle(_spMeta, sp.isAcceptableOrUnknown(data['sp']!, _spMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VariableStarRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VariableStarRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      ra: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}ra'],
      )!,
      dec: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}dec'],
      )!,
      maxMag: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}max'],
      )!,
      minMag: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}min'],
      )!,
      period: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}period'],
      ),
      epoch: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}epoch'],
      ),
      sp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sp'],
      ),
    );
  }

  @override
  $VariableStarTable createAlias(String alias) {
    return $VariableStarTable(attachedDatabase, alias);
  }
}

class VariableStarRow extends DataClass implements Insertable<VariableStarRow> {
  final String id;
  final String name;

  /// VSX variability type, e.g. `M`, `DCEP`, `EA/SD`.
  final String type;

  /// J2000 position, degrees.
  final double ra;
  final double dec;

  /// Brightest and faintest magnitude of the usual range.
  final double maxMag;
  final double minMag;

  /// Period, days.
  final double? period;

  /// Julian date of maximum light (of minimum for eclipsing and rotating
  /// types).
  final double? epoch;
  final String? sp;
  const VariableStarRow({
    required this.id,
    required this.name,
    required this.type,
    required this.ra,
    required this.dec,
    required this.maxMag,
    required this.minMag,
    this.period,
    this.epoch,
    this.sp,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    map['ra'] = Variable<double>(ra);
    map['dec'] = Variable<double>(dec);
    map['max'] = Variable<double>(maxMag);
    map['min'] = Variable<double>(minMag);
    if (!nullToAbsent || period != null) {
      map['period'] = Variable<double>(period);
    }
    if (!nullToAbsent || epoch != null) {
      map['epoch'] = Variable<double>(epoch);
    }
    if (!nullToAbsent || sp != null) {
      map['sp'] = Variable<String>(sp);
    }
    return map;
  }

  VariableStarCompanion toCompanion(bool nullToAbsent) {
    return VariableStarCompanion(
      id: Value(id),
      name: Value(name),
      type: Value(type),
      ra: Value(ra),
      dec: Value(dec),
      maxMag: Value(maxMag),
      minMag: Value(minMag),
      period: period == null && nullToAbsent
          ? const Value.absent()
          : Value(period),
      epoch: epoch == null && nullToAbsent
          ? const Value.absent()
          : Value(epoch),
      sp: sp == null && nullToAbsent ? const Value.absent() : Value(sp),
    );
  }

  factory VariableStarRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VariableStarRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      ra: serializer.fromJson<double>(json['ra']),
      dec: serializer.fromJson<double>(json['dec']),
      maxMag: serializer.fromJson<double>(json['maxMag']),
      minMag: serializer.fromJson<double>(json['minMag']),
      period: serializer.fromJson<double?>(json['period']),
      epoch: serializer.fromJson<double?>(json['epoch']),
      sp: serializer.fromJson<String?>(json['sp']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'ra': serializer.toJson<double>(ra),
      'dec': serializer.toJson<double>(dec),
      'maxMag': serializer.toJson<double>(maxMag),
      'minMag': serializer.toJson<double>(minMag),
      'period': serializer.toJson<double?>(period),
      'epoch': serializer.toJson<double?>(epoch),
      'sp': serializer.toJson<String?>(sp),
    };
  }

  VariableStarRow copyWith({
    String? id,
    String? name,
    String? type,
    double? ra,
    double? dec,
    double? maxMag,
    double? minMag,
    Value<double?> period = const Value.absent(),
    Value<double?> epoch = const Value.absent(),
    Value<String?> sp = const Value.absent(),
  }) => VariableStarRow(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    ra: ra ?? this.ra,
    dec: dec ?? this.dec,
    maxMag: maxMag ?? this.maxMag,
    minMag: minMag ?? this.minMag,
    period: period.present ? period.value : this.period,
    epoch: epoch.present ? epoch.value : this.epoch,
    sp: sp.present ? sp.value : this.sp,
  );
  VariableStarRow copyWithCompanion(VariableStarCompanion data) {
    return VariableStarRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      ra: data.ra.present ? data.ra.value : this.ra,
      dec: data.dec.present ? data.dec.value : this.dec,
      maxMag: data.maxMag.present ? data.maxMag.value : this.maxMag,
      minMag: data.minMag.present ? data.minMag.value : this.minMag,
      period: data.period.present ? data.period.value : this.period,
      epoch: data.epoch.present ? data.epoch.value : this.epoch,
      sp: data.sp.present ? data.sp.value : this.sp,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VariableStarRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('ra: $ra, ')
          ..write('dec: $dec, ')
          ..write('maxMag: $maxMag, ')
          ..write('minMag: $minMag, ')
          ..write('period: $period, ')
          ..write('epoch: $epoch, ')
          ..write('sp: $sp')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, type, ra, dec, maxMag, minMag, period, epoch, sp);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VariableStarRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.ra == this.ra &&
          other.dec == this.dec &&
          other.maxMag == this.maxMag &&
          other.minMag == this.minMag &&
          other.period == this.period &&
          other.epoch == this.epoch &&
          other.sp == this.sp);
}

class VariableStarCompanion extends UpdateCompanion<VariableStarRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> type;
  final Value<double> ra;
  final Value<double> dec;
  final Value<double> maxMag;
  final Value<double> minMag;
  final Value<double?> period;
  final Value<double?> epoch;
  final Value<String?> sp;
  final Value<int> rowid;
  const VariableStarCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.ra = const Value.absent(),
    this.dec = const Value.absent(),
    this.maxMag = const Value.absent(),
    this.minMag = const Value.absent(),
    this.period = const Value.absent(),
    this.epoch = const Value.absent(),
    this.sp = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VariableStarCompanion.insert({
    required String id,
    required String name,
    required String type,
    required double ra,
    required double dec,
    required double maxMag,
    required double minMag,
    this.period = const Value.absent(),
    this.epoch = const Value.absent(),
    this.sp = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       type = Value(type),
       ra = Value(ra),
       dec = Value(dec),
       maxMag = Value(maxMag),
       minMag = Value(minMag);
  static Insertable<VariableStarRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<double>? ra,
    Expression<double>? dec,
    Expression<double>? maxMag,
    Expression<double>? minMag,
    Expression<double>? period,
    Expression<double>? epoch,
    Expression<String>? sp,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (ra != null) 'ra': ra,
      if (dec != null) 'dec': dec,
      if (maxMag != null) 'max': maxMag,
      if (minMag != null) 'min': minMag,
      if (period != null) 'period': period,
      if (epoch != null) 'epoch': epoch,
      if (sp != null) 'sp': sp,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VariableStarCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? type,
    Value<double>? ra,
    Value<double>? dec,
    Value<double>? maxMag,
    Value<double>? minMag,
    Value<double?>? period,
    Value<double?>? epoch,
    Value<String?>? sp,
    Value<int>? rowid,
  }) {
    return VariableStarCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      ra: ra ?? this.ra,
      dec: dec ?? this.dec,
      maxMag: maxMag ?? this.maxMag,
      minMag: minMag ?? this.minMag,
      period: period ?? this.period,
      epoch: epoch ?? this.epoch,
      sp: sp ?? this.sp,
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
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (ra.present) {
      map['ra'] = Variable<double>(ra.value);
    }
    if (dec.present) {
      map['dec'] = Variable<double>(dec.value);
    }
    if (maxMag.present) {
      map['max'] = Variable<double>(maxMag.value);
    }
    if (minMag.present) {
      map['min'] = Variable<double>(minMag.value);
    }
    if (period.present) {
      map['period'] = Variable<double>(period.value);
    }
    if (epoch.present) {
      map['epoch'] = Variable<double>(epoch.value);
    }
    if (sp.present) {
      map['sp'] = Variable<String>(sp.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VariableStarCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('ra: $ra, ')
          ..write('dec: $dec, ')
          ..write('maxMag: $maxMag, ')
          ..write('minMag: $minMag, ')
          ..write('period: $period, ')
          ..write('epoch: $epoch, ')
          ..write('sp: $sp, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$CatalogDatabase extends GeneratedDatabase {
  _$CatalogDatabase(QueryExecutor e) : super(e);
  $CatalogDatabaseManager get managers => $CatalogDatabaseManager(this);
  late final $MetaTable meta = $MetaTable(this);
  late final $DsoTable dso = $DsoTable(this);
  late final $StarTable star = $StarTable(this);
  late final $DoubleStarTable doubleStar = $DoubleStarTable(this);
  late final $VariableStarTable variableStar = $VariableStarTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    meta,
    dso,
    star,
    doubleStar,
    variableStar,
  ];
}

typedef $$MetaTableCreateCompanionBuilder = MetaCompanion Function({
  required String key,
  required String value,
});
typedef $$MetaTableUpdateCompanionBuilder = MetaCompanion Function({
  Value<String> key,
  Value<String> value,
});

class $$MetaTableFilterComposer
    extends Composer<_$CatalogDatabase, $MetaTable> {
  $$MetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MetaTableOrderingComposer
    extends Composer<_$CatalogDatabase, $MetaTable> {
  $$MetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MetaTableAnnotationComposer
    extends Composer<_$CatalogDatabase, $MetaTable> {
  $$MetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$MetaTableTableManager
    extends
        RootTableManager<
          _$CatalogDatabase,
          $MetaTable,
          CatalogMetaRow,
          $$MetaTableFilterComposer,
          $$MetaTableOrderingComposer,
          $$MetaTableAnnotationComposer,
          $$MetaTableCreateCompanionBuilder,
          $$MetaTableUpdateCompanionBuilder,
          (
            CatalogMetaRow,
            BaseReferences<_$CatalogDatabase, $MetaTable, CatalogMetaRow>,
          ),
          CatalogMetaRow,
          PrefetchHooks Function()
        > {
  $$MetaTableTableManager(_$CatalogDatabase db, $MetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
          }) => MetaCompanion(key: key, value: value),
          createCompanionCallback: ({
            required String key,
            required String value,
          }) => MetaCompanion.insert(key: key, value: value),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MetaTable, CatalogMetaRow>(table),
                  BaseReferences<_$CatalogDatabase, $MetaTable, CatalogMetaRow>(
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

typedef $$MetaTableProcessedTableManager =
    ProcessedTableManager<
      _$CatalogDatabase,
      $MetaTable,
      CatalogMetaRow,
      $$MetaTableFilterComposer,
      $$MetaTableOrderingComposer,
      $$MetaTableAnnotationComposer,
      $$MetaTableCreateCompanionBuilder,
      $$MetaTableUpdateCompanionBuilder,
      (
        CatalogMetaRow,
        BaseReferences<_$CatalogDatabase, $MetaTable, CatalogMetaRow>,
      ),
      CatalogMetaRow,
      PrefetchHooks Function()
    >;
typedef $$DsoTableCreateCompanionBuilder = DsoCompanion Function({
  required String id,
  required String des,
  Value<int?> messier,
  Value<int?> caldwell,
  required String type,
  required double ra,
  required double dec,
  required String con,
  Value<double?> maj,
  Value<double?> min,
  Value<double?> pa,
  Value<double?> vmag,
  Value<double?> bmag,
  Value<double?> sb,
  Value<String?> hubble,
  Value<List<String>?> names,
  Value<String?> zh,
  Value<List<String>?> zhAlt,
  required bool zhDraft,
  Value<int> rowid,
});
typedef $$DsoTableUpdateCompanionBuilder = DsoCompanion Function({
  Value<String> id,
  Value<String> des,
  Value<int?> messier,
  Value<int?> caldwell,
  Value<String> type,
  Value<double> ra,
  Value<double> dec,
  Value<String> con,
  Value<double?> maj,
  Value<double?> min,
  Value<double?> pa,
  Value<double?> vmag,
  Value<double?> bmag,
  Value<double?> sb,
  Value<String?> hubble,
  Value<List<String>?> names,
  Value<String?> zh,
  Value<List<String>?> zhAlt,
  Value<bool> zhDraft,
  Value<int> rowid,
});

class $$DsoTableFilterComposer extends Composer<_$CatalogDatabase, $DsoTable> {
  $$DsoTableFilterComposer({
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

  ColumnFilters<String> get des => $composableBuilder(
    column: $table.des,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get messier => $composableBuilder(
    column: $table.messier,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get caldwell => $composableBuilder(
    column: $table.caldwell,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get ra => $composableBuilder(
    column: $table.ra,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get dec => $composableBuilder(
    column: $table.dec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get con => $composableBuilder(
    column: $table.con,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get maj => $composableBuilder(
    column: $table.maj,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get min => $composableBuilder(
    column: $table.min,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get pa => $composableBuilder(
    column: $table.pa,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get vmag => $composableBuilder(
    column: $table.vmag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get bmag => $composableBuilder(
    column: $table.bmag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get sb => $composableBuilder(
    column: $table.sb,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hubble => $composableBuilder(
    column: $table.hubble,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>?, List<String>, String>
  get names => $composableBuilder(
    column: $table.names,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get zh => $composableBuilder(
    column: $table.zh,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>?, List<String>, String>
  get zhAlt => $composableBuilder(
    column: $table.zhAlt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get zhDraft => $composableBuilder(
    column: $table.zhDraft,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DsoTableOrderingComposer
    extends Composer<_$CatalogDatabase, $DsoTable> {
  $$DsoTableOrderingComposer({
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

  ColumnOrderings<String> get des => $composableBuilder(
    column: $table.des,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get messier => $composableBuilder(
    column: $table.messier,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get caldwell => $composableBuilder(
    column: $table.caldwell,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get ra => $composableBuilder(
    column: $table.ra,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get dec => $composableBuilder(
    column: $table.dec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get con => $composableBuilder(
    column: $table.con,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get maj => $composableBuilder(
    column: $table.maj,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get min => $composableBuilder(
    column: $table.min,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get pa => $composableBuilder(
    column: $table.pa,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get vmag => $composableBuilder(
    column: $table.vmag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get bmag => $composableBuilder(
    column: $table.bmag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get sb => $composableBuilder(
    column: $table.sb,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hubble => $composableBuilder(
    column: $table.hubble,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get names => $composableBuilder(
    column: $table.names,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get zh => $composableBuilder(
    column: $table.zh,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get zhAlt => $composableBuilder(
    column: $table.zhAlt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get zhDraft => $composableBuilder(
    column: $table.zhDraft,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DsoTableAnnotationComposer
    extends Composer<_$CatalogDatabase, $DsoTable> {
  $$DsoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get des =>
      $composableBuilder(column: $table.des, builder: (column) => column);

  GeneratedColumn<int> get messier =>
      $composableBuilder(column: $table.messier, builder: (column) => column);

  GeneratedColumn<int> get caldwell =>
      $composableBuilder(column: $table.caldwell, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<double> get ra =>
      $composableBuilder(column: $table.ra, builder: (column) => column);

  GeneratedColumn<double> get dec =>
      $composableBuilder(column: $table.dec, builder: (column) => column);

  GeneratedColumn<String> get con =>
      $composableBuilder(column: $table.con, builder: (column) => column);

  GeneratedColumn<double> get maj =>
      $composableBuilder(column: $table.maj, builder: (column) => column);

  GeneratedColumn<double> get min =>
      $composableBuilder(column: $table.min, builder: (column) => column);

  GeneratedColumn<double> get pa =>
      $composableBuilder(column: $table.pa, builder: (column) => column);

  GeneratedColumn<double> get vmag =>
      $composableBuilder(column: $table.vmag, builder: (column) => column);

  GeneratedColumn<double> get bmag =>
      $composableBuilder(column: $table.bmag, builder: (column) => column);

  GeneratedColumn<double> get sb =>
      $composableBuilder(column: $table.sb, builder: (column) => column);

  GeneratedColumn<String> get hubble =>
      $composableBuilder(column: $table.hubble, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>?, String> get names =>
      $composableBuilder(column: $table.names, builder: (column) => column);

  GeneratedColumn<String> get zh =>
      $composableBuilder(column: $table.zh, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>?, String> get zhAlt =>
      $composableBuilder(column: $table.zhAlt, builder: (column) => column);

  GeneratedColumn<bool> get zhDraft =>
      $composableBuilder(column: $table.zhDraft, builder: (column) => column);
}

class $$DsoTableTableManager
    extends
        RootTableManager<
          _$CatalogDatabase,
          $DsoTable,
          DsoRow,
          $$DsoTableFilterComposer,
          $$DsoTableOrderingComposer,
          $$DsoTableAnnotationComposer,
          $$DsoTableCreateCompanionBuilder,
          $$DsoTableUpdateCompanionBuilder,
          (DsoRow, BaseReferences<_$CatalogDatabase, $DsoTable, DsoRow>),
          DsoRow,
          PrefetchHooks Function()
        > {
  $$DsoTableTableManager(_$CatalogDatabase db, $DsoTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DsoTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DsoTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DsoTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> des = const Value.absent(),
                Value<int?> messier = const Value.absent(),
                Value<int?> caldwell = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<double> ra = const Value.absent(),
                Value<double> dec = const Value.absent(),
                Value<String> con = const Value.absent(),
                Value<double?> maj = const Value.absent(),
                Value<double?> min = const Value.absent(),
                Value<double?> pa = const Value.absent(),
                Value<double?> vmag = const Value.absent(),
                Value<double?> bmag = const Value.absent(),
                Value<double?> sb = const Value.absent(),
                Value<String?> hubble = const Value.absent(),
                Value<List<String>?> names = const Value.absent(),
                Value<String?> zh = const Value.absent(),
                Value<List<String>?> zhAlt = const Value.absent(),
                Value<bool> zhDraft = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DsoCompanion(
                id: id,
                des: des,
                messier: messier,
                caldwell: caldwell,
                type: type,
                ra: ra,
                dec: dec,
                con: con,
                maj: maj,
                min: min,
                pa: pa,
                vmag: vmag,
                bmag: bmag,
                sb: sb,
                hubble: hubble,
                names: names,
                zh: zh,
                zhAlt: zhAlt,
                zhDraft: zhDraft,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String des,
                Value<int?> messier = const Value.absent(),
                Value<int?> caldwell = const Value.absent(),
                required String type,
                required double ra,
                required double dec,
                required String con,
                Value<double?> maj = const Value.absent(),
                Value<double?> min = const Value.absent(),
                Value<double?> pa = const Value.absent(),
                Value<double?> vmag = const Value.absent(),
                Value<double?> bmag = const Value.absent(),
                Value<double?> sb = const Value.absent(),
                Value<String?> hubble = const Value.absent(),
                Value<List<String>?> names = const Value.absent(),
                Value<String?> zh = const Value.absent(),
                Value<List<String>?> zhAlt = const Value.absent(),
                required bool zhDraft,
                Value<int> rowid = const Value.absent(),
              }) => DsoCompanion.insert(
                id: id,
                des: des,
                messier: messier,
                caldwell: caldwell,
                type: type,
                ra: ra,
                dec: dec,
                con: con,
                maj: maj,
                min: min,
                pa: pa,
                vmag: vmag,
                bmag: bmag,
                sb: sb,
                hubble: hubble,
                names: names,
                zh: zh,
                zhAlt: zhAlt,
                zhDraft: zhDraft,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DsoTable, DsoRow>(table),
                  BaseReferences<_$CatalogDatabase, $DsoTable, DsoRow>(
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

typedef $$DsoTableProcessedTableManager =
    ProcessedTableManager<
      _$CatalogDatabase,
      $DsoTable,
      DsoRow,
      $$DsoTableFilterComposer,
      $$DsoTableOrderingComposer,
      $$DsoTableAnnotationComposer,
      $$DsoTableCreateCompanionBuilder,
      $$DsoTableUpdateCompanionBuilder,
      (DsoRow, BaseReferences<_$CatalogDatabase, $DsoTable, DsoRow>),
      DsoRow,
      PrefetchHooks Function()
    >;
typedef $$StarTableCreateCompanionBuilder = StarCompanion Function({
  Value<int> id,
  Value<int?> hip,
  Value<int?> hr,
  Value<int?> hd,
  Value<String?> name,
  Value<String?> bayer,
  Value<int?> flam,
  Value<String?> con,
  required double ra,
  required double dec,
  required double mag,
  Value<String?> sp,
  Value<double?> bv,
  Value<double?> pmra,
  Value<double?> pmdec,
  Value<String?> variable,
  Value<String?> zh,
  Value<List<String>?> zhAlt,
  required bool zhDraft,
});
typedef $$StarTableUpdateCompanionBuilder = StarCompanion Function({
  Value<int> id,
  Value<int?> hip,
  Value<int?> hr,
  Value<int?> hd,
  Value<String?> name,
  Value<String?> bayer,
  Value<int?> flam,
  Value<String?> con,
  Value<double> ra,
  Value<double> dec,
  Value<double> mag,
  Value<String?> sp,
  Value<double?> bv,
  Value<double?> pmra,
  Value<double?> pmdec,
  Value<String?> variable,
  Value<String?> zh,
  Value<List<String>?> zhAlt,
  Value<bool> zhDraft,
});

class $$StarTableFilterComposer
    extends Composer<_$CatalogDatabase, $StarTable> {
  $$StarTableFilterComposer({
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

  ColumnFilters<int> get hip => $composableBuilder(
    column: $table.hip,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hr => $composableBuilder(
    column: $table.hr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hd => $composableBuilder(
    column: $table.hd,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bayer => $composableBuilder(
    column: $table.bayer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get flam => $composableBuilder(
    column: $table.flam,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get con => $composableBuilder(
    column: $table.con,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get ra => $composableBuilder(
    column: $table.ra,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get dec => $composableBuilder(
    column: $table.dec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get mag => $composableBuilder(
    column: $table.mag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sp => $composableBuilder(
    column: $table.sp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get bv => $composableBuilder(
    column: $table.bv,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get pmra => $composableBuilder(
    column: $table.pmra,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get pmdec => $composableBuilder(
    column: $table.pmdec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get variable => $composableBuilder(
    column: $table.variable,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get zh => $composableBuilder(
    column: $table.zh,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>?, List<String>, String>
  get zhAlt => $composableBuilder(
    column: $table.zhAlt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get zhDraft => $composableBuilder(
    column: $table.zhDraft,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StarTableOrderingComposer
    extends Composer<_$CatalogDatabase, $StarTable> {
  $$StarTableOrderingComposer({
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

  ColumnOrderings<int> get hip => $composableBuilder(
    column: $table.hip,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hr => $composableBuilder(
    column: $table.hr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hd => $composableBuilder(
    column: $table.hd,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bayer => $composableBuilder(
    column: $table.bayer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get flam => $composableBuilder(
    column: $table.flam,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get con => $composableBuilder(
    column: $table.con,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get ra => $composableBuilder(
    column: $table.ra,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get dec => $composableBuilder(
    column: $table.dec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get mag => $composableBuilder(
    column: $table.mag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sp => $composableBuilder(
    column: $table.sp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get bv => $composableBuilder(
    column: $table.bv,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get pmra => $composableBuilder(
    column: $table.pmra,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get pmdec => $composableBuilder(
    column: $table.pmdec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get variable => $composableBuilder(
    column: $table.variable,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get zh => $composableBuilder(
    column: $table.zh,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get zhAlt => $composableBuilder(
    column: $table.zhAlt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get zhDraft => $composableBuilder(
    column: $table.zhDraft,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StarTableAnnotationComposer
    extends Composer<_$CatalogDatabase, $StarTable> {
  $$StarTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get hip =>
      $composableBuilder(column: $table.hip, builder: (column) => column);

  GeneratedColumn<int> get hr =>
      $composableBuilder(column: $table.hr, builder: (column) => column);

  GeneratedColumn<int> get hd =>
      $composableBuilder(column: $table.hd, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get bayer =>
      $composableBuilder(column: $table.bayer, builder: (column) => column);

  GeneratedColumn<int> get flam =>
      $composableBuilder(column: $table.flam, builder: (column) => column);

  GeneratedColumn<String> get con =>
      $composableBuilder(column: $table.con, builder: (column) => column);

  GeneratedColumn<double> get ra =>
      $composableBuilder(column: $table.ra, builder: (column) => column);

  GeneratedColumn<double> get dec =>
      $composableBuilder(column: $table.dec, builder: (column) => column);

  GeneratedColumn<double> get mag =>
      $composableBuilder(column: $table.mag, builder: (column) => column);

  GeneratedColumn<String> get sp =>
      $composableBuilder(column: $table.sp, builder: (column) => column);

  GeneratedColumn<double> get bv =>
      $composableBuilder(column: $table.bv, builder: (column) => column);

  GeneratedColumn<double> get pmra =>
      $composableBuilder(column: $table.pmra, builder: (column) => column);

  GeneratedColumn<double> get pmdec =>
      $composableBuilder(column: $table.pmdec, builder: (column) => column);

  GeneratedColumn<String> get variable =>
      $composableBuilder(column: $table.variable, builder: (column) => column);

  GeneratedColumn<String> get zh =>
      $composableBuilder(column: $table.zh, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>?, String> get zhAlt =>
      $composableBuilder(column: $table.zhAlt, builder: (column) => column);

  GeneratedColumn<bool> get zhDraft =>
      $composableBuilder(column: $table.zhDraft, builder: (column) => column);
}

class $$StarTableTableManager
    extends
        RootTableManager<
          _$CatalogDatabase,
          $StarTable,
          StarRow,
          $$StarTableFilterComposer,
          $$StarTableOrderingComposer,
          $$StarTableAnnotationComposer,
          $$StarTableCreateCompanionBuilder,
          $$StarTableUpdateCompanionBuilder,
          (StarRow, BaseReferences<_$CatalogDatabase, $StarTable, StarRow>),
          StarRow,
          PrefetchHooks Function()
        > {
  $$StarTableTableManager(_$CatalogDatabase db, $StarTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StarTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StarTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StarTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> hip = const Value.absent(),
                Value<int?> hr = const Value.absent(),
                Value<int?> hd = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<String?> bayer = const Value.absent(),
                Value<int?> flam = const Value.absent(),
                Value<String?> con = const Value.absent(),
                Value<double> ra = const Value.absent(),
                Value<double> dec = const Value.absent(),
                Value<double> mag = const Value.absent(),
                Value<String?> sp = const Value.absent(),
                Value<double?> bv = const Value.absent(),
                Value<double?> pmra = const Value.absent(),
                Value<double?> pmdec = const Value.absent(),
                Value<String?> variable = const Value.absent(),
                Value<String?> zh = const Value.absent(),
                Value<List<String>?> zhAlt = const Value.absent(),
                Value<bool> zhDraft = const Value.absent(),
              }) => StarCompanion(
                id: id,
                hip: hip,
                hr: hr,
                hd: hd,
                name: name,
                bayer: bayer,
                flam: flam,
                con: con,
                ra: ra,
                dec: dec,
                mag: mag,
                sp: sp,
                bv: bv,
                pmra: pmra,
                pmdec: pmdec,
                variable: variable,
                zh: zh,
                zhAlt: zhAlt,
                zhDraft: zhDraft,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> hip = const Value.absent(),
                Value<int?> hr = const Value.absent(),
                Value<int?> hd = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<String?> bayer = const Value.absent(),
                Value<int?> flam = const Value.absent(),
                Value<String?> con = const Value.absent(),
                required double ra,
                required double dec,
                required double mag,
                Value<String?> sp = const Value.absent(),
                Value<double?> bv = const Value.absent(),
                Value<double?> pmra = const Value.absent(),
                Value<double?> pmdec = const Value.absent(),
                Value<String?> variable = const Value.absent(),
                Value<String?> zh = const Value.absent(),
                Value<List<String>?> zhAlt = const Value.absent(),
                required bool zhDraft,
              }) => StarCompanion.insert(
                id: id,
                hip: hip,
                hr: hr,
                hd: hd,
                name: name,
                bayer: bayer,
                flam: flam,
                con: con,
                ra: ra,
                dec: dec,
                mag: mag,
                sp: sp,
                bv: bv,
                pmra: pmra,
                pmdec: pmdec,
                variable: variable,
                zh: zh,
                zhAlt: zhAlt,
                zhDraft: zhDraft,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StarTable, StarRow>(table),
                  BaseReferences<_$CatalogDatabase, $StarTable, StarRow>(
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

typedef $$StarTableProcessedTableManager =
    ProcessedTableManager<
      _$CatalogDatabase,
      $StarTable,
      StarRow,
      $$StarTableFilterComposer,
      $$StarTableOrderingComposer,
      $$StarTableAnnotationComposer,
      $$StarTableCreateCompanionBuilder,
      $$StarTableUpdateCompanionBuilder,
      (StarRow, BaseReferences<_$CatalogDatabase, $StarTable, StarRow>),
      StarRow,
      PrefetchHooks Function()
    >;
typedef $$DoubleStarTableCreateCompanionBuilder = DoubleStarCompanion Function({
  required String id,
  required String wds,
  required String disc,
  Value<String?> comp,
  required double ra,
  required double dec,
  required double mag1,
  required double mag2,
  required double sep,
  Value<double?> pa,
  Value<int?> year,
  Value<String?> sp,
  Value<int> rowid,
});
typedef $$DoubleStarTableUpdateCompanionBuilder = DoubleStarCompanion Function({
  Value<String> id,
  Value<String> wds,
  Value<String> disc,
  Value<String?> comp,
  Value<double> ra,
  Value<double> dec,
  Value<double> mag1,
  Value<double> mag2,
  Value<double> sep,
  Value<double?> pa,
  Value<int?> year,
  Value<String?> sp,
  Value<int> rowid,
});

class $$DoubleStarTableFilterComposer
    extends Composer<_$CatalogDatabase, $DoubleStarTable> {
  $$DoubleStarTableFilterComposer({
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

  ColumnFilters<String> get wds => $composableBuilder(
    column: $table.wds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get disc => $composableBuilder(
    column: $table.disc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get comp => $composableBuilder(
    column: $table.comp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get ra => $composableBuilder(
    column: $table.ra,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get dec => $composableBuilder(
    column: $table.dec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get mag1 => $composableBuilder(
    column: $table.mag1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get mag2 => $composableBuilder(
    column: $table.mag2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get sep => $composableBuilder(
    column: $table.sep,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get pa => $composableBuilder(
    column: $table.pa,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sp => $composableBuilder(
    column: $table.sp,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DoubleStarTableOrderingComposer
    extends Composer<_$CatalogDatabase, $DoubleStarTable> {
  $$DoubleStarTableOrderingComposer({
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

  ColumnOrderings<String> get wds => $composableBuilder(
    column: $table.wds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get disc => $composableBuilder(
    column: $table.disc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get comp => $composableBuilder(
    column: $table.comp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get ra => $composableBuilder(
    column: $table.ra,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get dec => $composableBuilder(
    column: $table.dec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get mag1 => $composableBuilder(
    column: $table.mag1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get mag2 => $composableBuilder(
    column: $table.mag2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get sep => $composableBuilder(
    column: $table.sep,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get pa => $composableBuilder(
    column: $table.pa,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sp => $composableBuilder(
    column: $table.sp,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DoubleStarTableAnnotationComposer
    extends Composer<_$CatalogDatabase, $DoubleStarTable> {
  $$DoubleStarTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get wds =>
      $composableBuilder(column: $table.wds, builder: (column) => column);

  GeneratedColumn<String> get disc =>
      $composableBuilder(column: $table.disc, builder: (column) => column);

  GeneratedColumn<String> get comp =>
      $composableBuilder(column: $table.comp, builder: (column) => column);

  GeneratedColumn<double> get ra =>
      $composableBuilder(column: $table.ra, builder: (column) => column);

  GeneratedColumn<double> get dec =>
      $composableBuilder(column: $table.dec, builder: (column) => column);

  GeneratedColumn<double> get mag1 =>
      $composableBuilder(column: $table.mag1, builder: (column) => column);

  GeneratedColumn<double> get mag2 =>
      $composableBuilder(column: $table.mag2, builder: (column) => column);

  GeneratedColumn<double> get sep =>
      $composableBuilder(column: $table.sep, builder: (column) => column);

  GeneratedColumn<double> get pa =>
      $composableBuilder(column: $table.pa, builder: (column) => column);

  GeneratedColumn<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<String> get sp =>
      $composableBuilder(column: $table.sp, builder: (column) => column);
}

class $$DoubleStarTableTableManager
    extends
        RootTableManager<
          _$CatalogDatabase,
          $DoubleStarTable,
          DoubleStarRow,
          $$DoubleStarTableFilterComposer,
          $$DoubleStarTableOrderingComposer,
          $$DoubleStarTableAnnotationComposer,
          $$DoubleStarTableCreateCompanionBuilder,
          $$DoubleStarTableUpdateCompanionBuilder,
          (
            DoubleStarRow,
            BaseReferences<_$CatalogDatabase, $DoubleStarTable, DoubleStarRow>,
          ),
          DoubleStarRow,
          PrefetchHooks Function()
        > {
  $$DoubleStarTableTableManager(_$CatalogDatabase db, $DoubleStarTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DoubleStarTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DoubleStarTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DoubleStarTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> wds = const Value.absent(),
                Value<String> disc = const Value.absent(),
                Value<String?> comp = const Value.absent(),
                Value<double> ra = const Value.absent(),
                Value<double> dec = const Value.absent(),
                Value<double> mag1 = const Value.absent(),
                Value<double> mag2 = const Value.absent(),
                Value<double> sep = const Value.absent(),
                Value<double?> pa = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<String?> sp = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DoubleStarCompanion(
                id: id,
                wds: wds,
                disc: disc,
                comp: comp,
                ra: ra,
                dec: dec,
                mag1: mag1,
                mag2: mag2,
                sep: sep,
                pa: pa,
                year: year,
                sp: sp,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String wds,
                required String disc,
                Value<String?> comp = const Value.absent(),
                required double ra,
                required double dec,
                required double mag1,
                required double mag2,
                required double sep,
                Value<double?> pa = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<String?> sp = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DoubleStarCompanion.insert(
                id: id,
                wds: wds,
                disc: disc,
                comp: comp,
                ra: ra,
                dec: dec,
                mag1: mag1,
                mag2: mag2,
                sep: sep,
                pa: pa,
                year: year,
                sp: sp,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DoubleStarTable, DoubleStarRow>(table),
                  BaseReferences<
                    _$CatalogDatabase,
                    $DoubleStarTable,
                    DoubleStarRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DoubleStarTableProcessedTableManager =
    ProcessedTableManager<
      _$CatalogDatabase,
      $DoubleStarTable,
      DoubleStarRow,
      $$DoubleStarTableFilterComposer,
      $$DoubleStarTableOrderingComposer,
      $$DoubleStarTableAnnotationComposer,
      $$DoubleStarTableCreateCompanionBuilder,
      $$DoubleStarTableUpdateCompanionBuilder,
      (
        DoubleStarRow,
        BaseReferences<_$CatalogDatabase, $DoubleStarTable, DoubleStarRow>,
      ),
      DoubleStarRow,
      PrefetchHooks Function()
    >;
typedef $$VariableStarTableCreateCompanionBuilder =
    VariableStarCompanion Function({
      required String id,
      required String name,
      required String type,
      required double ra,
      required double dec,
      required double maxMag,
      required double minMag,
      Value<double?> period,
      Value<double?> epoch,
      Value<String?> sp,
      Value<int> rowid,
    });
typedef $$VariableStarTableUpdateCompanionBuilder =
    VariableStarCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> type,
      Value<double> ra,
      Value<double> dec,
      Value<double> maxMag,
      Value<double> minMag,
      Value<double?> period,
      Value<double?> epoch,
      Value<String?> sp,
      Value<int> rowid,
    });

class $$VariableStarTableFilterComposer
    extends Composer<_$CatalogDatabase, $VariableStarTable> {
  $$VariableStarTableFilterComposer({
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

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get ra => $composableBuilder(
    column: $table.ra,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get dec => $composableBuilder(
    column: $table.dec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get maxMag => $composableBuilder(
    column: $table.maxMag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get minMag => $composableBuilder(
    column: $table.minMag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get period => $composableBuilder(
    column: $table.period,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sp => $composableBuilder(
    column: $table.sp,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VariableStarTableOrderingComposer
    extends Composer<_$CatalogDatabase, $VariableStarTable> {
  $$VariableStarTableOrderingComposer({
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

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get ra => $composableBuilder(
    column: $table.ra,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get dec => $composableBuilder(
    column: $table.dec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get maxMag => $composableBuilder(
    column: $table.maxMag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get minMag => $composableBuilder(
    column: $table.minMag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get period => $composableBuilder(
    column: $table.period,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sp => $composableBuilder(
    column: $table.sp,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VariableStarTableAnnotationComposer
    extends Composer<_$CatalogDatabase, $VariableStarTable> {
  $$VariableStarTableAnnotationComposer({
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

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<double> get ra =>
      $composableBuilder(column: $table.ra, builder: (column) => column);

  GeneratedColumn<double> get dec =>
      $composableBuilder(column: $table.dec, builder: (column) => column);

  GeneratedColumn<double> get maxMag =>
      $composableBuilder(column: $table.maxMag, builder: (column) => column);

  GeneratedColumn<double> get minMag =>
      $composableBuilder(column: $table.minMag, builder: (column) => column);

  GeneratedColumn<double> get period =>
      $composableBuilder(column: $table.period, builder: (column) => column);

  GeneratedColumn<double> get epoch =>
      $composableBuilder(column: $table.epoch, builder: (column) => column);

  GeneratedColumn<String> get sp =>
      $composableBuilder(column: $table.sp, builder: (column) => column);
}

class $$VariableStarTableTableManager
    extends
        RootTableManager<
          _$CatalogDatabase,
          $VariableStarTable,
          VariableStarRow,
          $$VariableStarTableFilterComposer,
          $$VariableStarTableOrderingComposer,
          $$VariableStarTableAnnotationComposer,
          $$VariableStarTableCreateCompanionBuilder,
          $$VariableStarTableUpdateCompanionBuilder,
          (
            VariableStarRow,
            BaseReferences<
              _$CatalogDatabase,
              $VariableStarTable,
              VariableStarRow
            >,
          ),
          VariableStarRow,
          PrefetchHooks Function()
        > {
  $$VariableStarTableTableManager(
    _$CatalogDatabase db,
    $VariableStarTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VariableStarTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VariableStarTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VariableStarTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<double> ra = const Value.absent(),
                Value<double> dec = const Value.absent(),
                Value<double> maxMag = const Value.absent(),
                Value<double> minMag = const Value.absent(),
                Value<double?> period = const Value.absent(),
                Value<double?> epoch = const Value.absent(),
                Value<String?> sp = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VariableStarCompanion(
                id: id,
                name: name,
                type: type,
                ra: ra,
                dec: dec,
                maxMag: maxMag,
                minMag: minMag,
                period: period,
                epoch: epoch,
                sp: sp,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String type,
                required double ra,
                required double dec,
                required double maxMag,
                required double minMag,
                Value<double?> period = const Value.absent(),
                Value<double?> epoch = const Value.absent(),
                Value<String?> sp = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VariableStarCompanion.insert(
                id: id,
                name: name,
                type: type,
                ra: ra,
                dec: dec,
                maxMag: maxMag,
                minMag: minMag,
                period: period,
                epoch: epoch,
                sp: sp,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VariableStarTable, VariableStarRow>(table),
                  BaseReferences<
                    _$CatalogDatabase,
                    $VariableStarTable,
                    VariableStarRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VariableStarTableProcessedTableManager =
    ProcessedTableManager<
      _$CatalogDatabase,
      $VariableStarTable,
      VariableStarRow,
      $$VariableStarTableFilterComposer,
      $$VariableStarTableOrderingComposer,
      $$VariableStarTableAnnotationComposer,
      $$VariableStarTableCreateCompanionBuilder,
      $$VariableStarTableUpdateCompanionBuilder,
      (
        VariableStarRow,
        BaseReferences<_$CatalogDatabase, $VariableStarTable, VariableStarRow>,
      ),
      VariableStarRow,
      PrefetchHooks Function()
    >;

class $CatalogDatabaseManager {
  final _$CatalogDatabase _db;
  $CatalogDatabaseManager(this._db);
  $$MetaTableTableManager get meta => $$MetaTableTableManager(_db, _db.meta);
  $$DsoTableTableManager get dso => $$DsoTableTableManager(_db, _db.dso);
  $$StarTableTableManager get star => $$StarTableTableManager(_db, _db.star);
  $$DoubleStarTableTableManager get doubleStar =>
      $$DoubleStarTableTableManager(_db, _db.doubleStar);
  $$VariableStarTableTableManager get variableStar =>
      $$VariableStarTableTableManager(_db, _db.variableStar);
}
