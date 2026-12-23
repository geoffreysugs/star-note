import 'dart:convert' show jsonDecode;

import '../astro/night.dart';
import '../astro/types.dart';
import '../equipment/equipment_profile.dart';
import '../geo/observing_site.dart';
import '../geo/time_zone_rules.dart';
import '../plan/tonight_plan.dart';
import '../sky/observability.dart';
import '../weather/weather_models.dart';

/// Broad session type of a journal entry.
enum JournalObservationKind { night, solar, spectrum }

/// Kind of local media attached to a journal entry.
enum JournalAttachmentKind { photo, sketch }

/// Local photo or sketch attached to a [JournalEntry].
///
/// Media files stay on the local device by default (PROJECT_PLAN §4.13); only
/// their local path (typically relative to the app's journal media folder) and
/// metadata are stored in the journal entry.
class JournalAttachment {
  JournalAttachment({
    required this.id,
    required this.kind,
    required this.localPath,
    this.caption,
    DateTime? capturedAtUtc,
  }) : capturedAtUtc = capturedAtUtc?.toUtc() {
    if (id.trim().isEmpty) {
      throw ArgumentError('attachment id must not be empty');
    }
    if (localPath.trim().isEmpty || localPath.contains('\x00')) {
      throw ArgumentError('attachment localPath is invalid');
    }
  }

  factory JournalAttachment.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('journal attachment is not an object');
    }
    final Object? rawId = json['id'];
    final Object? rawKind = json['kind'];
    final Object? rawPath = json['localPath'];
    final Object? rawCaption = json['caption'];
    final Object? rawCaptured = json['capturedAtUtc'];
    if (rawId is! String || rawId.trim().isEmpty) {
      throw const FormatException('journal attachment "id" is invalid');
    }
    if (rawKind is! String) {
      throw const FormatException('journal attachment "kind" is missing');
    }
    final JournalAttachmentKind? kind = _enumByNameOrNull(
      JournalAttachmentKind.values,
      rawKind,
    );
    if (kind == null) {
      throw FormatException('unknown journal attachment kind: $rawKind');
    }
    if (rawPath is! String ||
        rawPath.trim().isEmpty ||
        rawPath.contains('\x00')) {
      throw const FormatException('journal attachment "localPath" is invalid');
    }
    if (rawCaption != null && rawCaption is! String) {
      throw const FormatException('journal attachment "caption" is mistyped');
    }
    DateTime? captured;
    if (rawCaptured != null) {
      if (rawCaptured is! String) {
        throw const FormatException(
          'journal attachment "capturedAtUtc" is mistyped',
        );
      }
      captured = DateTime.tryParse(rawCaptured)?.toUtc();
      if (captured == null) {
        throw const FormatException(
          'journal attachment "capturedAtUtc" is invalid',
        );
      }
    }
    return JournalAttachment(
      id: rawId,
      kind: kind,
      localPath: rawPath,
      caption: rawCaption as String?,
      capturedAtUtc: captured,
    );
  }

  static const Object _keep = Object();

  final String id;
  final JournalAttachmentKind kind;

  /// Local file path (relative to app media folder or local absolute path).
  final String localPath;
  final String? caption;
  final DateTime? capturedAtUtc;

  JournalAttachment copyWith({
    String? id,
    JournalAttachmentKind? kind,
    String? localPath,
    Object? caption = _keep,
    Object? capturedAtUtc = _keep,
  }) => JournalAttachment(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    localPath: localPath ?? this.localPath,
    caption: identical(caption, _keep) ? this.caption : caption as String?,
    capturedAtUtc: identical(capturedAtUtc, _keep)
        ? this.capturedAtUtc
        : capturedAtUtc as DateTime?,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'kind': kind.name,
    'localPath': localPath,
    if (caption != null) 'caption': caption,
    if (capturedAtUtc != null)
      'capturedAtUtc': capturedAtUtc!.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is JournalAttachment &&
      other.id == id &&
      other.kind == kind &&
      other.localPath == localPath &&
      other.caption == caption &&
      other.capturedAtUtc == capturedAtUtc;

  @override
  int get hashCode => Object.hash(id, kind, localPath, caption, capturedAtUtc);
}

/// Snapshot of the observed celestial target.
class JournalTarget {
  JournalTarget({
    required this.id,
    required this.designation,
    this.secondaryDesignation,
    this.englishName,
    this.chineseName,
    this.category,
    this.dsoType,
    this.messierNumber,
    this.caldwellNumber,
    this.spectralType,
    this.observationKind = JournalObservationKind.night,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError('target id must not be empty');
    }
    if (designation.trim().isEmpty) {
      throw ArgumentError('target designation must not be empty');
    }
    if (messierNumber != null && (messierNumber! < 1 || messierNumber! > 110)) {
      throw ArgumentError('messierNumber out of range: $messierNumber');
    }
    if (caldwellNumber != null &&
        (caldwellNumber! < 1 || caldwellNumber! > 109)) {
      throw ArgumentError('caldwellNumber out of range: $caldwellNumber');
    }
  }

  factory JournalTarget.fromCandidate(
    CatalogCandidate candidate, {
    JournalObservationKind observationKind = JournalObservationKind.night,
  }) => JournalTarget(
    id: candidate.id,
    designation: candidate.designation,
    secondaryDesignation: candidate.secondaryDesignation,
    englishName: candidate.englishName,
    chineseName: candidate.chineseName,
    category: candidate.category,
    dsoType: candidate.dsoType,
    messierNumber: candidate.messierNumber,
    caldwellNumber: candidate.caldwellNumber,
    spectralType: candidate.spectralType,
    observationKind: observationKind,
  );

  factory JournalTarget.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('journal target is not an object');
    }
    final String id = _reqNonEmptyString(json, 'id', 'journal target');
    final String designation = _reqNonEmptyString(
      json,
      'designation',
      'journal target',
    );
    final String? secondary = _optString(
      json,
      'secondaryDesignation',
      'journal target',
    );
    final String? englishName = _optString(
      json,
      'englishName',
      'journal target',
    );
    final String? chineseName = _optString(
      json,
      'chineseName',
      'journal target',
    );
    final String? rawCategory = _optString(json, 'category', 'journal target');
    final TargetCategory? category = rawCategory == null
        ? null
        : _enumByNameOrNull(TargetCategory.values, rawCategory);
    if (rawCategory != null && category == null) {
      throw FormatException('unknown journal target category: $rawCategory');
    }
    final String? dsoType = _optString(json, 'dsoType', 'journal target');
    final int? messier = _optInt(json, 'messierNumber', 'journal target');
    final int? caldwell = _optInt(json, 'caldwellNumber', 'journal target');
    if (messier != null && (messier < 1 || messier > 110)) {
      throw const FormatException('journal target messierNumber out of range');
    }
    if (caldwell != null && (caldwell < 1 || caldwell > 109)) {
      throw const FormatException('journal target caldwellNumber out of range');
    }
    final String? spectralType = _optString(
      json,
      'spectralType',
      'journal target',
    );
    final String? rawKind = _optString(
      json,
      'observationKind',
      'journal target',
    );
    final JournalObservationKind observationKind = rawKind == null
        ? JournalObservationKind.night
        : (_enumByNameOrNull(JournalObservationKind.values, rawKind) ??
              (throw FormatException(
                'unknown journal observationKind: $rawKind',
              )));

    return JournalTarget(
      id: id,
      designation: designation,
      secondaryDesignation: secondary,
      englishName: englishName,
      chineseName: chineseName,
      category: category,
      dsoType: dsoType,
      messierNumber: messier,
      caldwellNumber: caldwell,
      spectralType: spectralType,
      observationKind: observationKind,
    );
  }

  static const Object _keep = Object();

  final String id;
  final String designation;
  final String? secondaryDesignation;
  final String? englishName;
  final String? chineseName;
  final TargetCategory? category;
  final String? dsoType;
  final int? messierNumber;
  final int? caldwellNumber;
  final String? spectralType;
  final JournalObservationKind observationKind;

  JournalTarget copyWith({
    String? id,
    String? designation,
    Object? secondaryDesignation = _keep,
    Object? englishName = _keep,
    Object? chineseName = _keep,
    Object? category = _keep,
    Object? dsoType = _keep,
    Object? messierNumber = _keep,
    Object? caldwellNumber = _keep,
    Object? spectralType = _keep,
    JournalObservationKind? observationKind,
  }) => JournalTarget(
    id: id ?? this.id,
    designation: designation ?? this.designation,
    secondaryDesignation: identical(secondaryDesignation, _keep)
        ? this.secondaryDesignation
        : secondaryDesignation as String?,
    englishName: identical(englishName, _keep)
        ? this.englishName
        : englishName as String?,
    chineseName: identical(chineseName, _keep)
        ? this.chineseName
        : chineseName as String?,
    category: identical(category, _keep)
        ? this.category
        : category as TargetCategory?,
    dsoType: identical(dsoType, _keep) ? this.dsoType : dsoType as String?,
    messierNumber: identical(messierNumber, _keep)
        ? this.messierNumber
        : messierNumber as int?,
    caldwellNumber: identical(caldwellNumber, _keep)
        ? this.caldwellNumber
        : caldwellNumber as int?,
    spectralType: identical(spectralType, _keep)
        ? this.spectralType
        : spectralType as String?,
    observationKind: observationKind ?? this.observationKind,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'designation': designation,
    if (secondaryDesignation != null)
      'secondaryDesignation': secondaryDesignation,
    if (englishName != null) 'englishName': englishName,
    if (chineseName != null) 'chineseName': chineseName,
    if (category != null) 'category': category!.name,
    if (dsoType != null) 'dsoType': dsoType,
    if (messierNumber != null) 'messierNumber': messierNumber,
    if (caldwellNumber != null) 'caldwellNumber': caldwellNumber,
    if (spectralType != null) 'spectralType': spectralType,
    'observationKind': observationKind.name,
  };

  @override
  bool operator ==(Object other) =>
      other is JournalTarget &&
      other.id == id &&
      other.designation == designation &&
      other.secondaryDesignation == secondaryDesignation &&
      other.englishName == englishName &&
      other.chineseName == chineseName &&
      other.category == category &&
      other.dsoType == dsoType &&
      other.messierNumber == messierNumber &&
      other.caldwellNumber == caldwellNumber &&
      other.spectralType == spectralType &&
      other.observationKind == observationKind;

  @override
  int get hashCode => Object.hash(
    id,
    designation,
    secondaryDesignation,
    englishName,
    chineseName,
    category,
    dsoType,
    messierNumber,
    caldwellNumber,
    spectralType,
    observationKind,
  );
}

/// Snapshot of the observing site at the time of the observation.
class JournalSiteSnapshot {
  JournalSiteSnapshot({
    required this.name,
    required this.latitudeDeg,
    required this.longitudeDeg,
    required this.elevationM,
    required this.timeZoneId,
    this.siteId,
  }) {
    if (name.trim().isEmpty) {
      throw ArgumentError('site snapshot name must not be empty');
    }
    if (!latitudeDeg.isFinite || latitudeDeg < -90 || latitudeDeg > 90) {
      throw ArgumentError('site snapshot latitude out of range: $latitudeDeg');
    }
    if (!longitudeDeg.isFinite || longitudeDeg < -180 || longitudeDeg > 180) {
      throw ArgumentError(
        'site snapshot longitude out of range: $longitudeDeg',
      );
    }
    if (!elevationM.isFinite) {
      throw ArgumentError('site snapshot elevation is not finite');
    }
    if (timeZoneId.trim().isEmpty) {
      throw ArgumentError('site snapshot timeZoneId must not be empty');
    }
  }

  factory JournalSiteSnapshot.fromSite(ObservingSite site) =>
      JournalSiteSnapshot(
        siteId: site.id,
        name: site.name,
        latitudeDeg: site.latitudeDeg,
        longitudeDeg: site.longitudeDeg,
        elevationM: site.elevationM,
        timeZoneId: site.timeZoneId,
      );

  factory JournalSiteSnapshot.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('journal site snapshot is not an object');
    }
    final String? siteId = _optString(json, 'siteId', 'journal site');
    final String name = _reqNonEmptyString(json, 'name', 'journal site');
    final double lat = _reqDouble(json, 'latitudeDeg', 'journal site');
    final double lon = _reqDouble(json, 'longitudeDeg', 'journal site');
    final double elev = _reqDouble(json, 'elevationM', 'journal site');
    final String tz = _reqNonEmptyString(json, 'timeZoneId', 'journal site');
    if (lat < -90 || lat > 90 || lon < -180 || lon > 180) {
      throw const FormatException('journal site coordinates out of range');
    }
    return JournalSiteSnapshot(
      siteId: siteId,
      name: name,
      latitudeDeg: lat,
      longitudeDeg: lon,
      elevationM: elev,
      timeZoneId: tz,
    );
  }

  static const Object _keep = Object();

  final String? siteId;
  final String name;
  final double latitudeDeg;
  final double longitudeDeg;
  final double elevationM;
  final String timeZoneId;

  Observer get observer => Observer(
    latitudeDeg: latitudeDeg,
    longitudeDeg: longitudeDeg,
    elevationM: elevationM,
  );

  JournalSiteSnapshot copyWith({
    Object? siteId = _keep,
    String? name,
    double? latitudeDeg,
    double? longitudeDeg,
    double? elevationM,
    String? timeZoneId,
  }) => JournalSiteSnapshot(
    siteId: identical(siteId, _keep) ? this.siteId : siteId as String?,
    name: name ?? this.name,
    latitudeDeg: latitudeDeg ?? this.latitudeDeg,
    longitudeDeg: longitudeDeg ?? this.longitudeDeg,
    elevationM: elevationM ?? this.elevationM,
    timeZoneId: timeZoneId ?? this.timeZoneId,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    if (siteId != null) 'siteId': siteId,
    'name': name,
    'latitudeDeg': latitudeDeg,
    'longitudeDeg': longitudeDeg,
    'elevationM': elevationM,
    'timeZoneId': timeZoneId,
  };

  @override
  bool operator ==(Object other) =>
      other is JournalSiteSnapshot &&
      other.siteId == siteId &&
      other.name == name &&
      other.latitudeDeg == latitudeDeg &&
      other.longitudeDeg == longitudeDeg &&
      other.elevationM == elevationM &&
      other.timeZoneId == timeZoneId;

  @override
  int get hashCode => Object.hash(
    siteId,
    name,
    latitudeDeg,
    longitudeDeg,
    elevationM,
    timeZoneId,
  );
}

/// Snapshot of the equipment used for an observation.
class JournalEquipmentSnapshot {
  JournalEquipmentSnapshot({
    required this.name,
    this.equipmentId,
    this.opticsKind,
    this.apertureMm,
    List<ObservingFilter> filters = const <ObservingFilter>[],
    this.spectrograph = SpectrographKind.none,
  }) : filters = List<ObservingFilter>.unmodifiable(filters) {
    if (apertureMm != null && (!apertureMm!.isFinite || apertureMm! <= 0)) {
      throw ArgumentError('equipment apertureMm must be positive: $apertureMm');
    }
  }

  factory JournalEquipmentSnapshot.fromProfile(EquipmentProfile profile) =>
      JournalEquipmentSnapshot(
        equipmentId: profile.id,
        name: profile.name,
        opticsKind: profile.opticsKind,
        apertureMm: profile.apertureMm,
        filters: profile.filters.toList(growable: false),
        spectrograph: profile.spectrograph,
      );

  factory JournalEquipmentSnapshot.fromInstrument(
    Instrument instrument, {
    String name = '',
  }) {
    final bool isNakedEye = instrument.maxMagnification <= 1;
    final OpticsKind opticsKind = isNakedEye
        ? OpticsKind.nakedEye
        : (instrument.minMagnification == instrument.maxMagnification
              ? OpticsKind.binoculars
              : OpticsKind.telescope);
    return JournalEquipmentSnapshot(
      name: name,
      opticsKind: opticsKind,
      apertureMm: isNakedEye ? null : instrument.apertureMm,
    );
  }

  factory JournalEquipmentSnapshot.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException(
        'journal equipment snapshot is not an object',
      );
    }
    final String? equipmentId = _optString(
      json,
      'equipmentId',
      'journal equipment',
    );
    final Object? rawName = json['name'];
    if (rawName is! String) {
      throw const FormatException('journal equipment "name" is missing');
    }
    final String? rawOptics = _optString(
      json,
      'opticsKind',
      'journal equipment',
    );
    final OpticsKind? opticsKind = rawOptics == null
        ? null
        : _enumByNameOrNull(OpticsKind.values, rawOptics);
    if (rawOptics != null && opticsKind == null) {
      throw FormatException('unknown journal opticsKind: $rawOptics');
    }
    final double? apertureMm = _optDouble(
      json,
      'apertureMm',
      'journal equipment',
    );
    if (apertureMm != null && apertureMm <= 0) {
      throw const FormatException('journal equipment apertureMm must be > 0');
    }
    final List<ObservingFilter> filters = <ObservingFilter>[];
    final Object? rawFilters = json['filters'];
    if (rawFilters != null) {
      if (rawFilters is! List<Object?>) {
        throw const FormatException(
          'journal equipment "filters" is not a list',
        );
      }
      for (final Object? item in rawFilters) {
        if (item is! String) {
          throw const FormatException('journal equipment filter is mistyped');
        }
        final ObservingFilter? f = _enumByNameOrNull(
          ObservingFilter.values,
          item,
        );
        if (f == null) {
          throw FormatException('unknown journal observing filter: $item');
        }
        filters.add(f);
      }
    }
    final String? rawSpec = _optString(
      json,
      'spectrograph',
      'journal equipment',
    );
    final SpectrographKind spectrograph = rawSpec == null
        ? SpectrographKind.none
        : (_enumByNameOrNull(SpectrographKind.values, rawSpec) ??
              (throw FormatException(
                'unknown journal spectrograph: $rawSpec',
              )));

    return JournalEquipmentSnapshot(
      equipmentId: equipmentId,
      name: rawName,
      opticsKind: opticsKind,
      apertureMm: apertureMm,
      filters: filters,
      spectrograph: spectrograph,
    );
  }

  static const Object _keep = Object();

  final String? equipmentId;
  final String name;
  final OpticsKind? opticsKind;
  final double? apertureMm;
  final List<ObservingFilter> filters;
  final SpectrographKind spectrograph;

  JournalEquipmentSnapshot copyWith({
    Object? equipmentId = _keep,
    String? name,
    Object? opticsKind = _keep,
    Object? apertureMm = _keep,
    List<ObservingFilter>? filters,
    SpectrographKind? spectrograph,
  }) => JournalEquipmentSnapshot(
    equipmentId: identical(equipmentId, _keep)
        ? this.equipmentId
        : equipmentId as String?,
    name: name ?? this.name,
    opticsKind: identical(opticsKind, _keep)
        ? this.opticsKind
        : opticsKind as OpticsKind?,
    apertureMm: identical(apertureMm, _keep)
        ? this.apertureMm
        : apertureMm as double?,
    filters: filters ?? this.filters,
    spectrograph: spectrograph ?? this.spectrograph,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    if (equipmentId != null) 'equipmentId': equipmentId,
    'name': name,
    if (opticsKind != null) 'opticsKind': opticsKind!.name,
    if (apertureMm != null) 'apertureMm': apertureMm,
    if (filters.isNotEmpty)
      'filters': <String>[for (final ObservingFilter f in filters) f.name],
    if (spectrograph != SpectrographKind.none)
      'spectrograph': spectrograph.name,
  };

  @override
  bool operator ==(Object other) =>
      other is JournalEquipmentSnapshot &&
      other.equipmentId == equipmentId &&
      other.name == name &&
      other.opticsKind == opticsKind &&
      other.apertureMm == apertureMm &&
      _listEquals(other.filters, filters) &&
      other.spectrograph == spectrograph;

  @override
  int get hashCode => Object.hash(
    equipmentId,
    name,
    opticsKind,
    apertureMm,
    Object.hashAll(filters),
    spectrograph,
  );
}

/// Snapshot of the Moon's phase and illumination at the time of observation.
class JournalMoonSnapshot {
  JournalMoonSnapshot({
    required this.phaseAngleDeg,
    required this.illuminatedFraction,
    required this.isWaxing,
    this.isUp,
    this.altitudeDeg,
  }) {
    if (!phaseAngleDeg.isFinite || phaseAngleDeg < 0 || phaseAngleDeg > 360) {
      throw ArgumentError('moon phaseAngleDeg out of range: $phaseAngleDeg');
    }
    if (!illuminatedFraction.isFinite ||
        illuminatedFraction < 0 ||
        illuminatedFraction > 1) {
      throw ArgumentError(
        'moon illuminatedFraction out of range: $illuminatedFraction',
      );
    }
    if (altitudeDeg != null &&
        (!altitudeDeg!.isFinite || altitudeDeg! < -90 || altitudeDeg! > 90)) {
      throw ArgumentError('moon altitudeDeg out of range: $altitudeDeg');
    }
  }

  factory JournalMoonSnapshot.fromMoonState(MoonState state) =>
      JournalMoonSnapshot(
        phaseAngleDeg: state.phaseAngleDeg,
        illuminatedFraction: state.illuminatedFraction,
        isWaxing: state.isWaxing,
        isUp: state.isUp,
        altitudeDeg: state.position.horizontal.altitudeDeg,
      );

  factory JournalMoonSnapshot.fromNightSummary(MoonNightSummary summary) =>
      JournalMoonSnapshot(
        phaseAngleDeg: summary.phaseAngleDeg,
        illuminatedFraction: summary.illuminatedFraction,
        isWaxing: summary.isWaxing,
        isUp: summary.isUpDuringDark,
      );

  /// Computes the exact Moon state at [utc] for [observer] using [MoonState.at].
  factory JournalMoonSnapshot.at(DateTime utc, Observer observer) =>
      JournalMoonSnapshot.fromMoonState(MoonState.at(utc, observer));

  factory JournalMoonSnapshot.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('journal moon snapshot is not an object');
    }
    final double phase = _reqDouble(json, 'phaseAngleDeg', 'journal moon');
    final double illum = _reqDouble(
      json,
      'illuminatedFraction',
      'journal moon',
    );
    final Object? rawWaxing = json['isWaxing'];
    if (rawWaxing is! bool) {
      throw const FormatException('journal moon "isWaxing" is missing');
    }
    final Object? rawUp = json['isUp'];
    if (rawUp != null && rawUp is! bool) {
      throw const FormatException('journal moon "isUp" is mistyped');
    }
    final double? alt = _optDouble(json, 'altitudeDeg', 'journal moon');
    if (phase < 0 ||
        phase > 360 ||
        illum < 0 ||
        illum > 1 ||
        (alt != null && (alt < -90 || alt > 90))) {
      throw const FormatException('journal moon fields out of range');
    }
    return JournalMoonSnapshot(
      phaseAngleDeg: phase,
      illuminatedFraction: illum,
      isWaxing: rawWaxing,
      isUp: rawUp as bool?,
      altitudeDeg: alt,
    );
  }

  /// 0 new, 90 first quarter, 180 full, 270 last quarter.
  final double phaseAngleDeg;

  /// 0..1 illuminated fraction of the Moon's disc.
  final double illuminatedFraction;
  final bool isWaxing;
  final bool? isUp;
  final double? altitudeDeg;

  Map<String, Object?> toJson() => <String, Object?>{
    'phaseAngleDeg': phaseAngleDeg,
    'illuminatedFraction': illuminatedFraction,
    'isWaxing': isWaxing,
    if (isUp != null) 'isUp': isUp,
    if (altitudeDeg != null) 'altitudeDeg': altitudeDeg,
  };

  @override
  bool operator ==(Object other) =>
      other is JournalMoonSnapshot &&
      other.phaseAngleDeg == phaseAngleDeg &&
      other.illuminatedFraction == illuminatedFraction &&
      other.isWaxing == isWaxing &&
      other.isUp == isUp &&
      other.altitudeDeg == altitudeDeg;

  @override
  int get hashCode => Object.hash(
    phaseAngleDeg,
    illuminatedFraction,
    isWaxing,
    isUp,
    altitudeDeg,
  );
}

/// Optional meteorological snapshot captured at the time of observation.
class JournalWeatherSnapshot {
  JournalWeatherSnapshot({
    required this.cloudCoverPct,
    this.effectiveCloudPct,
    this.relativeHumidityPct,
    this.temperatureC,
    this.dewPointC,
    this.windSpeedKmh,
    this.transparency,
    this.seeing,
    this.dewRisk,
  }) {
    if (!cloudCoverPct.isFinite || cloudCoverPct < 0 || cloudCoverPct > 100) {
      throw ArgumentError('weather cloudCoverPct out of range: $cloudCoverPct');
    }
    if (effectiveCloudPct != null &&
        (!effectiveCloudPct!.isFinite ||
            effectiveCloudPct! < 0 ||
            effectiveCloudPct! > 100)) {
      throw ArgumentError(
        'weather effectiveCloudPct out of range: $effectiveCloudPct',
      );
    }
    if (relativeHumidityPct != null &&
        (!relativeHumidityPct!.isFinite ||
            relativeHumidityPct! < 0 ||
            relativeHumidityPct! > 100)) {
      throw ArgumentError(
        'weather relativeHumidityPct out of range: $relativeHumidityPct',
      );
    }
    if (temperatureC != null && !temperatureC!.isFinite) {
      throw ArgumentError('weather temperatureC is not finite');
    }
    if (dewPointC != null && !dewPointC!.isFinite) {
      throw ArgumentError('weather dewPointC is not finite');
    }
    if (windSpeedKmh != null &&
        (!windSpeedKmh!.isFinite || windSpeedKmh! < 0)) {
      throw ArgumentError('weather windSpeedKmh out of range: $windSpeedKmh');
    }
  }

  factory JournalWeatherSnapshot.fromHourlyConditions(
    HourlyAstronomyConditions conditions,
  ) => JournalWeatherSnapshot(
    cloudCoverPct: conditions.weather.cloudCoverPct,
    effectiveCloudPct: conditions.effectiveCloudPct,
    relativeHumidityPct: conditions.weather.relativeHumidityPct,
    temperatureC: conditions.weather.temperatureC,
    dewPointC: conditions.weather.dewPointC,
    windSpeedKmh: conditions.weather.windSpeedKmh,
    transparency: conditions.transparency,
    seeing: conditions.seeing,
    dewRisk: conditions.dewRisk,
  );

  factory JournalWeatherSnapshot.fromNightSummary(
    NightWeatherSummary summary,
  ) => JournalWeatherSnapshot(
    cloudCoverPct: summary.meanCloudPct,
    effectiveCloudPct: summary.meanCloudPct,
    relativeHumidityPct: summary.meanHumidityPct,
    dewPointC: summary.meanDewPointC,
    windSpeedKmh: summary.meanWindKmh,
    transparency: summary.transparency,
    seeing: summary.seeing,
    dewRisk: summary.dewRisk,
  );

  factory JournalWeatherSnapshot.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('journal weather snapshot is not an object');
    }
    final double cloud = _reqDouble(json, 'cloudCoverPct', 'journal weather');
    final double? effCloud = _optDouble(
      json,
      'effectiveCloudPct',
      'journal weather',
    );
    final double? rh = _optDouble(
      json,
      'relativeHumidityPct',
      'journal weather',
    );
    final double? temp = _optDouble(json, 'temperatureC', 'journal weather');
    final double? dew = _optDouble(json, 'dewPointC', 'journal weather');
    final double? wind = _optDouble(json, 'windSpeedKmh', 'journal weather');
    final String? rawTrans = _optString(
      json,
      'transparency',
      'journal weather',
    );
    final TransparencyLevel? trans = rawTrans == null
        ? null
        : (_enumByNameOrNull(TransparencyLevel.values, rawTrans) ??
              (throw FormatException('unknown transparency level: $rawTrans')));
    final String? rawSeeing = _optString(json, 'seeing', 'journal weather');
    final SeeingLevel? seeing = rawSeeing == null
        ? null
        : (_enumByNameOrNull(SeeingLevel.values, rawSeeing) ??
              (throw FormatException('unknown seeing level: $rawSeeing')));
    final Object? rawDewRisk = json['dewRisk'];
    if (rawDewRisk != null && rawDewRisk is! bool) {
      throw const FormatException('journal weather "dewRisk" is mistyped');
    }
    if (cloud < 0 ||
        cloud > 100 ||
        (effCloud != null && (effCloud < 0 || effCloud > 100)) ||
        (rh != null && (rh < 0 || rh > 100)) ||
        (wind != null && wind < 0)) {
      throw const FormatException('journal weather fields out of range');
    }
    return JournalWeatherSnapshot(
      cloudCoverPct: cloud,
      effectiveCloudPct: effCloud,
      relativeHumidityPct: rh,
      temperatureC: temp,
      dewPointC: dew,
      windSpeedKmh: wind,
      transparency: trans,
      seeing: seeing,
      dewRisk: rawDewRisk as bool?,
    );
  }

  final double cloudCoverPct;
  final double? effectiveCloudPct;
  final double? relativeHumidityPct;
  final double? temperatureC;
  final double? dewPointC;
  final double? windSpeedKmh;
  final TransparencyLevel? transparency;
  final SeeingLevel? seeing;
  final bool? dewRisk;

  Map<String, Object?> toJson() => <String, Object?>{
    'cloudCoverPct': cloudCoverPct,
    if (effectiveCloudPct != null) 'effectiveCloudPct': effectiveCloudPct,
    if (relativeHumidityPct != null) 'relativeHumidityPct': relativeHumidityPct,
    if (temperatureC != null) 'temperatureC': temperatureC,
    if (dewPointC != null) 'dewPointC': dewPointC,
    if (windSpeedKmh != null) 'windSpeedKmh': windSpeedKmh,
    if (transparency != null) 'transparency': transparency!.name,
    if (seeing != null) 'seeing': seeing!.name,
    if (dewRisk != null) 'dewRisk': dewRisk,
  };

  @override
  bool operator ==(Object other) =>
      other is JournalWeatherSnapshot &&
      other.cloudCoverPct == cloudCoverPct &&
      other.effectiveCloudPct == effectiveCloudPct &&
      other.relativeHumidityPct == relativeHumidityPct &&
      other.temperatureC == temperatureC &&
      other.dewPointC == dewPointC &&
      other.windSpeedKmh == windSpeedKmh &&
      other.transparency == transparency &&
      other.seeing == seeing &&
      other.dewRisk == dewRisk;

  @override
  int get hashCode => Object.hash(
    cloudCoverPct,
    effectiveCloudPct,
    relativeHumidityPct,
    temperatureC,
    dewPointC,
    windSpeedKmh,
    transparency,
    seeing,
    dewRisk,
  );
}

/// One logged astronomical observation.
class JournalEntry {
  JournalEntry({
    required this.id,
    required DateTime observedAtUtc,
    required this.target,
    required this.site,
    required this.equipment,
    required this.moon,
    LocalDate? observingDate,
    this.weather,
    this.seeingRating,
    this.transparencyRating,
    this.skyMpsas,
    this.notes = '',
    List<JournalAttachment> attachments = const <JournalAttachment>[],
  }) : observedAtUtc = _toUtcMillis(observedAtUtc),
       observingDate =
           observingDate ??
           deriveObservingDate(_toUtcMillis(observedAtUtc), site.timeZoneId),
       attachments = List<JournalAttachment>.unmodifiable(attachments) {
    if (id.trim().isEmpty) {
      throw ArgumentError('journal entry id must not be empty');
    }
    if (seeingRating != null &&
        (seeingRating! < minRating || seeingRating! > maxRating)) {
      throw ArgumentError('seeingRating must be 1..5: $seeingRating');
    }
    if (transparencyRating != null &&
        (transparencyRating! < minRating || transparencyRating! > maxRating)) {
      throw ArgumentError(
        'transparencyRating must be 1..5: $transparencyRating',
      );
    }
    if (skyMpsas != null && !isSkyReading(skyMpsas!)) {
      throw ArgumentError('skyMpsas out of range: $skyMpsas');
    }
  }

  factory JournalEntry.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('journal entry is not an object');
    }
    final String id = _reqNonEmptyString(json, 'id', 'journal entry');
    final String rawTime = _reqNonEmptyString(
      json,
      'observedAtUtc',
      'journal entry',
    );
    final DateTime? observedAt = DateTime.tryParse(rawTime)?.toUtc();
    if (observedAt == null) {
      throw const FormatException('journal entry "observedAtUtc" is invalid');
    }
    final String? rawDate = _optString(json, 'observingDate', 'journal entry');
    final LocalDate? observingDate = rawDate == null
        ? null
        : parseLocalDateIso(rawDate);
    if (rawDate != null && observingDate == null) {
      throw FormatException(
        'journal entry "observingDate" is invalid: $rawDate',
      );
    }
    final JournalTarget target = JournalTarget.fromJson(json['target']);
    final JournalSiteSnapshot site = JournalSiteSnapshot.fromJson(json['site']);
    final JournalEquipmentSnapshot equipment =
        JournalEquipmentSnapshot.fromJson(json['equipment']);
    final JournalMoonSnapshot moon = JournalMoonSnapshot.fromJson(json['moon']);
    final JournalWeatherSnapshot? weather = json['weather'] == null
        ? null
        : JournalWeatherSnapshot.fromJson(json['weather']);
    final int? seeingRating = _optInt(json, 'seeingRating', 'journal entry');
    final int? transparencyRating = _optInt(
      json,
      'transparencyRating',
      'journal entry',
    );
    if (seeingRating != null &&
        (seeingRating < minRating || seeingRating > maxRating)) {
      throw const FormatException('journal entry seeingRating out of range');
    }
    if (transparencyRating != null &&
        (transparencyRating < minRating || transparencyRating > maxRating)) {
      throw const FormatException(
        'journal entry transparencyRating out of range',
      );
    }
    final double? skyMpsas = _optDouble(json, 'skyMpsas', 'journal entry');
    if (skyMpsas != null && !isSkyReading(skyMpsas)) {
      throw const FormatException('journal entry skyMpsas out of range');
    }
    final String notes = _optString(json, 'notes', 'journal entry') ?? '';
    final List<JournalAttachment> attachments = <JournalAttachment>[];
    final Object? rawAttachments = json['attachments'];
    if (rawAttachments != null) {
      if (rawAttachments is! List<Object?>) {
        throw const FormatException(
          'journal entry "attachments" is not a list',
        );
      }
      for (final Object? item in rawAttachments) {
        attachments.add(JournalAttachment.fromJson(item));
      }
    }
    return JournalEntry(
      id: id,
      observedAtUtc: observedAt,
      observingDate: observingDate,
      target: target,
      site: site,
      equipment: equipment,
      moon: moon,
      weather: weather,
      seeingRating: seeingRating,
      transparencyRating: transparencyRating,
      skyMpsas: skyMpsas,
      notes: notes,
      attachments: attachments,
    );
  }

  static JournalEntry parse(String jsonText) {
    final Object? decoded;
    try {
      decoded = jsonDecode(jsonText);
    } on FormatException catch (e) {
      throw FormatException('invalid journal entry JSON: ${e.message}');
    }
    return JournalEntry.fromJson(decoded);
  }

  /// [DateTime.now] carries microseconds but user.sqlite stores milliseconds;
  /// truncating here keeps an entry equal to itself after a database round
  /// trip, so re-saving it does not bump `updated_at`.
  static DateTime _toUtcMillis(DateTime t) =>
      DateTime.fromMillisecondsSinceEpoch(
        t.toUtc().millisecondsSinceEpoch,
        isUtc: true,
      );

  /// Computes the observing evening [LocalDate] for [utc] in [timeZoneId].
  ///
  /// Falls back to the UTC evening date (with the same 06:00 cutoff) if
  /// [timeZoneId] is not recognised by [TimeZoneRules].
  static LocalDate deriveObservingDate(DateTime utc, String timeZoneId) {
    final DateTime t = utc.toUtc();
    if (TimeZoneRules.isKnown(timeZoneId)) {
      return LocalDate.forObservingInstant(t, timeZoneId);
    }
    final DateTime evening = t.hour < 6
        ? t.subtract(const Duration(days: 1))
        : t;
    return LocalDate(evening.year, evening.month, evening.day);
  }

  /// Parses an ISO `YYYY-MM-DD` string into a [LocalDate], or `null` if invalid.
  static LocalDate? parseLocalDateIso(String iso) {
    final RegExpMatch? m = _isoDatePattern.firstMatch(iso);
    if (m == null) {
      return null;
    }
    final int y = int.parse(m.group(1)!);
    final int mo = int.parse(m.group(2)!);
    final int d = int.parse(m.group(3)!);
    final DateTime check = DateTime.utc(y, mo, d);
    if (check.year != y || check.month != mo || check.day != d) {
      return null;
    }
    return LocalDate(y, mo, d);
  }

  static final RegExp _isoDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
  static const Object _keep = Object();

  /// Minimum observer quality rating (1 = poor, 5 = excellent).
  static const int minRating = 1;

  /// Maximum observer quality rating (1 = poor, 5 = excellent).
  static const int maxRating = 5;

  final String id;

  /// Exact observation timestamp in UTC.
  final DateTime observedAtUtc;

  /// Local observing evening date (`YYYY-MM-DD`, using the 06:00 local cutoff).
  final LocalDate observingDate;

  final JournalTarget target;
  final JournalSiteSnapshot site;
  final JournalEquipmentSnapshot equipment;
  final JournalMoonSnapshot moon;
  final JournalWeatherSnapshot? weather;

  /// Observer's subjective seeing rating, 1..5 (optional).
  final int? seeingRating;

  /// Observer's subjective transparency rating, 1..5 (optional).
  final int? transparencyRating;

  /// Measured or estimated zenith sky brightness in mag/arcsec² (optional).
  final double? skyMpsas;

  /// Whether [mpsas] is a sky brightness an entry can hold.
  static bool isSkyReading(double mpsas) =>
      mpsas.isFinite && mpsas >= 10.0 && mpsas <= 25.0;

  /// Observer's free-form notes.
  final String notes;

  /// Local photo and sketch attachments.
  final List<JournalAttachment> attachments;

  List<JournalAttachment> get photos => <JournalAttachment>[
    for (final JournalAttachment a in attachments)
      if (a.kind == JournalAttachmentKind.photo) a,
  ];

  List<JournalAttachment> get sketches => <JournalAttachment>[
    for (final JournalAttachment a in attachments)
      if (a.kind == JournalAttachmentKind.sketch) a,
  ];

  List<String> get photoPaths => <String>[
    for (final JournalAttachment a in photos) a.localPath,
  ];

  List<String> get sketchPaths => <String>[
    for (final JournalAttachment a in sketches) a.localPath,
  ];

  JournalEntry copyWith({
    String? id,
    DateTime? observedAtUtc,
    LocalDate? observingDate,
    JournalTarget? target,
    JournalSiteSnapshot? site,
    JournalEquipmentSnapshot? equipment,
    JournalMoonSnapshot? moon,
    Object? weather = _keep,
    Object? seeingRating = _keep,
    Object? transparencyRating = _keep,
    Object? skyMpsas = _keep,
    String? notes,
    List<JournalAttachment>? attachments,
  }) => JournalEntry(
    id: id ?? this.id,
    observedAtUtc: observedAtUtc ?? this.observedAtUtc,
    observingDate: observingDate ?? this.observingDate,
    target: target ?? this.target,
    site: site ?? this.site,
    equipment: equipment ?? this.equipment,
    moon: moon ?? this.moon,
    weather: identical(weather, _keep)
        ? this.weather
        : weather as JournalWeatherSnapshot?,
    seeingRating: identical(seeingRating, _keep)
        ? this.seeingRating
        : seeingRating as int?,
    transparencyRating: identical(transparencyRating, _keep)
        ? this.transparencyRating
        : transparencyRating as int?,
    skyMpsas: identical(skyMpsas, _keep) ? this.skyMpsas : skyMpsas as double?,
    notes: notes ?? this.notes,
    attachments: attachments ?? this.attachments,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'observedAtUtc': observedAtUtc.toIso8601String(),
    'observingDate': observingDate.iso,
    'target': target.toJson(),
    'site': site.toJson(),
    'equipment': equipment.toJson(),
    'moon': moon.toJson(),
    if (weather != null) 'weather': weather!.toJson(),
    if (seeingRating != null) 'seeingRating': seeingRating,
    if (transparencyRating != null) 'transparencyRating': transparencyRating,
    if (skyMpsas != null) 'skyMpsas': skyMpsas,
    'notes': notes,
    if (attachments.isNotEmpty)
      'attachments': <Map<String, Object?>>[
        for (final JournalAttachment a in attachments) a.toJson(),
      ],
  };

  @override
  bool operator ==(Object other) =>
      other is JournalEntry &&
      other.id == id &&
      other.observedAtUtc == observedAtUtc &&
      other.observingDate == observingDate &&
      other.target == target &&
      other.site == site &&
      other.equipment == equipment &&
      other.moon == moon &&
      other.weather == weather &&
      other.seeingRating == seeingRating &&
      other.transparencyRating == transparencyRating &&
      other.skyMpsas == skyMpsas &&
      other.notes == notes &&
      _listEquals(other.attachments, attachments);

  @override
  int get hashCode => Object.hash(
    id,
    observedAtUtc,
    observingDate,
    target,
    site,
    equipment,
    moon,
    weather,
    seeingRating,
    transparencyRating,
    skyMpsas,
    notes,
    Object.hashAll(attachments),
  );
}

// ---------------------------------------------------------------------------
// JSON validation helpers
// ---------------------------------------------------------------------------

T? _enumByNameOrNull<T extends Enum>(List<T> values, String name) {
  for (final T value in values) {
    if (value.name == name) {
      return value;
    }
  }
  return null;
}

String _reqNonEmptyString(
  Map<String, Object?> json,
  String key,
  String context,
) {
  final Object? v = json[key];
  if (v is String && v.trim().isNotEmpty) {
    return v;
  }
  throw FormatException('$context "$key" is missing or empty');
}

String? _optString(Map<String, Object?> json, String key, String context) {
  final Object? v = json[key];
  if (v == null) {
    return null;
  }
  if (v is String) {
    return v;
  }
  throw FormatException('$context "$key" is mistyped');
}

double _reqDouble(Map<String, Object?> json, String key, String context) {
  final Object? v = json[key];
  if (v is num && v.isFinite) {
    return v.toDouble();
  }
  throw FormatException('$context "$key" is missing or invalid');
}

double? _optDouble(Map<String, Object?> json, String key, String context) {
  final Object? v = json[key];
  if (v == null) {
    return null;
  }
  if (v is num && v.isFinite) {
    return v.toDouble();
  }
  throw FormatException('$context "$key" is mistyped');
}

int? _optInt(Map<String, Object?> json, String key, String context) {
  final Object? v = json[key];
  if (v == null) {
    return null;
  }
  if (v is int) {
    return v;
  }
  throw FormatException('$context "$key" is mistyped');
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) {
    return false;
  }
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}
