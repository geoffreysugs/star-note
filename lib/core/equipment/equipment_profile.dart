import 'dart:convert' show JsonEncoder, jsonDecode;
import 'dart:math' as math;

import '../sky/observability.dart';

/// Broad optical class of an observing instrument.
enum OpticsKind { nakedEye, binoculars, telescope }

/// Optical filters attached to an instrument.
///
/// Solar filters ([solarWhiteLight], [solarHAlpha], [solarCaK]) are explicit
/// because solar observing modules must verify a certified solar filter before
/// showing telescope recommendations.
enum ObservingFilter {
  solarWhiteLight,
  solarHAlpha,
  solarCaK,
  lightPollution,
  uhc,
  oiii,
  dualBand,
  hAlpha,
  sII;

  /// True when this filter is a solar filter.
  bool get isSolar => switch (this) {
    ObservingFilter.solarWhiteLight ||
    ObservingFilter.solarHAlpha ||
    ObservingFilter.solarCaK => true,
    _ => false,
  };
}

/// Spectroscopic capability of an equipment setup.
enum SpectrographKind {
  /// No spectroscopic accessory.
  none,

  /// Low-resolution transmission grating (R ≈ 100, e.g. Star Analyser 100).
  transmissionGrating,

  /// Medium- or high-resolution slit spectrograph (R ≈ 1000+).
  highResSpectrograph,
}

/// Observer experience mode (PROJECT_PLAN §3.2).
enum ExperienceLevel { beginner, advanced }

/// Camera sensor specification for imaging FOV and plate-scale estimates.
class CameraSpec {
  CameraSpec({
    required this.sensorWidthMm,
    required this.sensorHeightMm,
    required this.pixelSizeUm,
  }) {
    if (validate(
          sensorWidthMm: sensorWidthMm,
          sensorHeightMm: sensorHeightMm,
          pixelSizeUm: pixelSizeUm,
        ) !=
        null) {
      throw ArgumentError('invalid camera spec');
    }
  }

  /// Throws [FormatException] for missing, mistyped, or out-of-range fields.
  factory CameraSpec.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('camera is not an object');
    }
    double readNum(String key) {
      final Object? v = json[key];
      if (v is! num) {
        throw FormatException('camera field "$key" is missing or mistyped');
      }
      return v.toDouble();
    }

    final double w = readNum('sensorWidthMm');
    final double h = readNum('sensorHeightMm');
    final double px = readNum('pixelSizeUm');
    final EquipmentProblem? problem = validate(
      sensorWidthMm: w,
      sensorHeightMm: h,
      pixelSizeUm: px,
    );
    if (problem != null) {
      throw FormatException('camera spec is invalid: $problem');
    }
    return CameraSpec(sensorWidthMm: w, sensorHeightMm: h, pixelSizeUm: px);
  }

  static const double minSensorMm = 1;
  static const double maxSensorMm = 100;
  static const double minPixelUm = 0.5;
  static const double maxPixelUm = 50;

  final double sensorWidthMm;
  final double sensorHeightMm;
  final double pixelSizeUm;

  static EquipmentProblem? validate({
    required double sensorWidthMm,
    required double sensorHeightMm,
    required double pixelSizeUm,
  }) {
    if (!sensorWidthMm.isFinite ||
        sensorWidthMm < minSensorMm ||
        sensorWidthMm > maxSensorMm ||
        !sensorHeightMm.isFinite ||
        sensorHeightMm < minSensorMm ||
        sensorHeightMm > maxSensorMm) {
      return EquipmentProblem.cameraSensor;
    }
    if (!pixelSizeUm.isFinite ||
        pixelSizeUm < minPixelUm ||
        pixelSizeUm > maxPixelUm) {
      return EquipmentProblem.cameraPixel;
    }
    return null;
  }

  Map<String, Object> toJson() => <String, Object>{
    'sensorWidthMm': sensorWidthMm,
    'sensorHeightMm': sensorHeightMm,
    'pixelSizeUm': pixelSizeUm,
  };

  @override
  bool operator ==(Object other) =>
      other is CameraSpec &&
      other.sensorWidthMm == sensorWidthMm &&
      other.sensorHeightMm == sensorHeightMm &&
      other.pixelSizeUm == pixelSizeUm;

  @override
  int get hashCode => Object.hash(sensorWidthMm, sensorHeightMm, pixelSizeUm);

  @override
  String toString() =>
      'CameraSpec(${sensorWidthMm}x${sensorHeightMm}mm, ${pixelSizeUm}um)';
}

/// Why a set of values cannot form an [EquipmentProfile].
enum EquipmentProblem {
  nameEmpty,
  nameTooLong,
  aperture,
  magnification,
  focalLength,
  lightLoss,
  eyepiece,
  cameraSensor,
  cameraPixel,
}

/// A saved observing equipment configuration.
///
/// Converts to [Instrument] for the observability scoring model, and holds
/// optical, filter, camera, mount, and spectroscopy metadata used across
/// planning, solar safety checks, and imaging estimates.
class EquipmentProfile {
  EquipmentProfile({
    required this.id,
    required this.name,
    required this.opticsKind,
    this.apertureMm,
    this.magnification,
    this.focalLengthMm,
    double? lightLossMag,
    List<double> eyepieceFocalLengthsMm = const <double>[],
    this.camera,
    this.hasEquatorialMount = false,
    this.hasGuider = false,
    Set<ObservingFilter> filters = const <ObservingFilter>{},
    this.spectrograph = SpectrographKind.none,
  }) : lightLossMag = lightLossMag ?? defaultLightLoss(opticsKind),
       eyepieceFocalLengthsMm = List<double>.unmodifiable(
         eyepieceFocalLengthsMm,
       ),
       filters = Set<ObservingFilter>.unmodifiable(filters) {
    final EquipmentProblem? problem = validate(
      name: name,
      opticsKind: opticsKind,
      apertureMm: apertureMm,
      magnification: magnification,
      focalLengthMm: focalLengthMm,
      lightLossMag: this.lightLossMag,
      eyepieceFocalLengthsMm: this.eyepieceFocalLengthsMm,
      camera: camera,
    );
    if (id.isEmpty || problem != null) {
      throw ArgumentError('invalid equipment: ${problem ?? 'empty id'}');
    }
  }

  /// Throws [FormatException] for missing, mistyped, or out-of-range fields.
  factory EquipmentProfile.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('equipment profile is not an object');
    }
    T field<T>(String key) {
      final Object? v = json[key];
      if (v is! T) {
        throw FormatException('equipment field "$key" is missing or mistyped');
      }
      return v;
    }

    double? optionalNum(String key) {
      final Object? v = json[key];
      if (v == null) {
        return null;
      }
      if (v is! num) {
        throw FormatException('equipment field "$key" is mistyped');
      }
      return v.toDouble();
    }

    final String id = field<String>('id');
    final String name = field<String>('name');
    final OpticsKind opticsKind = _parseEnum(
      OpticsKind.values,
      field<String>('opticsKind'),
      'opticsKind',
    );
    final double? apertureMm = optionalNum('apertureMm');
    final double? magnification = optionalNum('magnification');
    final double? focalLengthMm = optionalNum('focalLengthMm');
    final double? lightLossMag = optionalNum('lightLossMag');

    final List<double> eyepieces = <double>[];
    final Object? rawEyepieces = json['eyepiecesMm'];
    if (rawEyepieces != null) {
      if (rawEyepieces is! List<Object?>) {
        throw const FormatException(
          'equipment field "eyepiecesMm" is mistyped',
        );
      }
      for (final Object? item in rawEyepieces) {
        if (item is! num) {
          throw const FormatException(
            'equipment field "eyepiecesMm" has non-numeric item',
          );
        }
        eyepieces.add(item.toDouble());
      }
    }

    final Object? rawCamera = json['camera'];
    final CameraSpec? camera = rawCamera == null
        ? null
        : CameraSpec.fromJson(rawCamera);

    final Object? rawEq = json['hasEquatorialMount'];
    if (rawEq != null && rawEq is! bool) {
      throw const FormatException(
        'equipment field "hasEquatorialMount" is mistyped',
      );
    }
    final Object? rawGuider = json['hasGuider'];
    if (rawGuider != null && rawGuider is! bool) {
      throw const FormatException('equipment field "hasGuider" is mistyped');
    }

    final Set<ObservingFilter> filters = <ObservingFilter>{};
    final Object? rawFilters = json['filters'];
    if (rawFilters != null) {
      if (rawFilters is! List<Object?>) {
        throw const FormatException('equipment field "filters" is mistyped');
      }
      for (final Object? item in rawFilters) {
        if (item is! String) {
          throw const FormatException(
            'equipment field "filters" has non-string item',
          );
        }
        filters.add(_parseEnum(ObservingFilter.values, item, 'filters'));
      }
    }

    final Object? rawSpec = json['spectrograph'];
    final SpectrographKind spectrograph;
    if (rawSpec == null) {
      spectrograph = SpectrographKind.none;
    } else if (rawSpec is String) {
      spectrograph = _parseEnum(
        SpectrographKind.values,
        rawSpec,
        'spectrograph',
      );
    } else {
      throw const FormatException('equipment field "spectrograph" is mistyped');
    }

    final double resolvedLightLoss =
        lightLossMag ?? defaultLightLoss(opticsKind);
    final EquipmentProblem? problem = validate(
      name: name,
      opticsKind: opticsKind,
      apertureMm: apertureMm,
      magnification: magnification,
      focalLengthMm: focalLengthMm,
      lightLossMag: resolvedLightLoss,
      eyepieceFocalLengthsMm: eyepieces,
      camera: camera,
    );
    if (id.isEmpty || problem != null) {
      throw FormatException(
        'equipment "$id" is invalid: ${problem ?? 'empty id'}',
      );
    }

    return EquipmentProfile(
      id: id,
      name: name,
      opticsKind: opticsKind,
      apertureMm: apertureMm,
      magnification: magnification,
      focalLengthMm: focalLengthMm,
      lightLossMag: resolvedLightLoss,
      eyepieceFocalLengthsMm: eyepieces,
      camera: camera,
      hasEquatorialMount: (rawEq as bool?) ?? false,
      hasGuider: (rawGuider as bool?) ?? false,
      filters: filters,
      spectrograph: spectrograph,
    );
  }

  static const Object _keep = Object();

  static const int maxNameLength = 60;
  static const double minApertureMm = Instrument.eyePupilMm;
  static const double maxApertureMm = 2000;
  static const double minMagnification = 1;
  static const double maxMagnification = 200;
  static const double minFocalLengthMm = 50;
  static const double maxFocalLengthMm = 20000;
  static const double minLightLossMag = 0;
  static const double maxLightLossMag = 2.0;
  static const double minEyepieceMm = 1;
  static const double maxEyepieceMm = 100;

  static double defaultLightLoss(OpticsKind kind) => switch (kind) {
    OpticsKind.nakedEye => 0.0,
    OpticsKind.binoculars => 0.3,
    OpticsKind.telescope => 0.4,
  };

  /// Stable identifier; never shown.
  final String id;

  final String name;
  final OpticsKind opticsKind;

  /// Objective aperture in mm. Required for binoculars and telescopes.
  final double? apertureMm;

  /// Fixed magnification for binoculars.
  final double? magnification;

  /// Focal length in mm (optional for telescopes).
  final double? focalLengthMm;

  /// Transmission / central-obstruction loss in magnitudes.
  final double lightLossMag;

  /// Eyepiece focal lengths in mm (optional for telescopes).
  final List<double> eyepieceFocalLengthsMm;

  /// Optional imaging camera.
  final CameraSpec? camera;

  final bool hasEquatorialMount;
  final bool hasGuider;

  final Set<ObservingFilter> filters;
  final SpectrographKind spectrograph;

  /// True when the user has declared at least one solar filter on this profile.
  ///
  /// This is a persistent self-declaration only (a filter may later be damaged
  /// or missing); solar observing modules must still require an explicit
  /// pre-observation safety check on every session before showing telescope
  /// recommendations.
  bool get hasSolarFilter => filters.any((ObservingFilter f) => f.isSolar);

  /// The solar filters configured on this profile.
  Set<ObservingFilter> get solarFilters =>
      filters.where((ObservingFilter f) => f.isSolar).toSet();

  /// Focal ratio (f/D) when both aperture and focal length are known.
  double? get focalRatio {
    final double? fl = focalLengthMm;
    final double? ap = apertureMm;
    if (fl == null || ap == null || ap <= 0) {
      return null;
    }
    return fl / ap;
  }

  /// Magnifications for each configured eyepiece when focal length is known.
  List<double> get eyepieceMagnifications {
    final double? fl = focalLengthMm;
    if (fl == null || eyepieceFocalLengthsMm.isEmpty) {
      return const <double>[];
    }
    return <double>[for (final double ep in eyepieceFocalLengthsMm) fl / ep];
  }

  /// Camera plate scale in arcsec/pixel when camera and focal length are set.
  double? get imageScaleArcsecPerPx {
    final CameraSpec? c = camera;
    final double? fl = focalLengthMm;
    if (c == null || fl == null || fl <= 0) {
      return null;
    }
    return 206.264806 * c.pixelSizeUm / fl;
  }

  /// Camera field of view (width, height) in arcminutes when camera and focal
  /// length are set.
  ({double widthArcmin, double heightArcmin})? get cameraFovArcmin {
    final CameraSpec? c = camera;
    final double? fl = focalLengthMm;
    if (c == null || fl == null || fl <= 0) {
      return null;
    }
    const double radToArcmin = 180 / math.pi * 60;
    return (
      widthArcmin: 2 * math.atan(c.sensorWidthMm / (2 * fl)) * radToArcmin,
      heightArcmin: 2 * math.atan(c.sensorHeightMm / (2 * fl)) * radToArcmin,
    );
  }

  /// Converts this profile to the scoring model's [Instrument].
  Instrument toInstrument() => switch (opticsKind) {
    OpticsKind.nakedEye => const Instrument.nakedEye(),
    OpticsKind.binoculars => Instrument.binoculars(
      apertureMm: apertureMm!,
      magnification: magnification!,
    ),
    OpticsKind.telescope => Instrument.telescope(
      apertureMm: apertureMm!,
      lightLossMag: lightLossMag,
    ),
  };

  /// The first problem with these values, or null if valid.
  static EquipmentProblem? validate({
    required String name,
    required OpticsKind opticsKind,
    required double? apertureMm,
    required double? magnification,
    required double? focalLengthMm,
    required double lightLossMag,
    List<double> eyepieceFocalLengthsMm = const <double>[],
    CameraSpec? camera,
  }) {
    if (name.trim().isEmpty) {
      return EquipmentProblem.nameEmpty;
    }
    if (name.length > maxNameLength) {
      return EquipmentProblem.nameTooLong;
    }
    if (!lightLossMag.isFinite ||
        lightLossMag < minLightLossMag ||
        lightLossMag > maxLightLossMag) {
      return EquipmentProblem.lightLoss;
    }
    switch (opticsKind) {
      case OpticsKind.nakedEye:
        break;
      case OpticsKind.binoculars:
        if (apertureMm == null ||
            !apertureMm.isFinite ||
            apertureMm < minApertureMm ||
            apertureMm > maxApertureMm) {
          return EquipmentProblem.aperture;
        }
        if (magnification == null ||
            !magnification.isFinite ||
            magnification < minMagnification ||
            magnification > maxMagnification) {
          return EquipmentProblem.magnification;
        }
      case OpticsKind.telescope:
        if (apertureMm == null ||
            !apertureMm.isFinite ||
            apertureMm < minApertureMm ||
            apertureMm > maxApertureMm) {
          return EquipmentProblem.aperture;
        }
        if (focalLengthMm != null &&
            (!focalLengthMm.isFinite ||
                focalLengthMm < minFocalLengthMm ||
                focalLengthMm > maxFocalLengthMm)) {
          return EquipmentProblem.focalLength;
        }
    }
    for (final double ep in eyepieceFocalLengthsMm) {
      if (!ep.isFinite || ep < minEyepieceMm || ep > maxEyepieceMm) {
        return EquipmentProblem.eyepiece;
      }
    }
    if (camera != null) {
      final EquipmentProblem? cp = CameraSpec.validate(
        sensorWidthMm: camera.sensorWidthMm,
        sensorHeightMm: camera.sensorHeightMm,
        pixelSizeUm: camera.pixelSizeUm,
      );
      if (cp != null) {
        return cp;
      }
    }
    return null;
  }

  EquipmentProfile copyWith({
    String? name,
    OpticsKind? opticsKind,
    Object? apertureMm = _keep,
    Object? magnification = _keep,
    Object? focalLengthMm = _keep,
    double? lightLossMag,
    List<double>? eyepieceFocalLengthsMm,
    Object? camera = _keep,
    bool? hasEquatorialMount,
    bool? hasGuider,
    Set<ObservingFilter>? filters,
    SpectrographKind? spectrograph,
  }) => EquipmentProfile(
    id: id,
    name: name ?? this.name,
    opticsKind: opticsKind ?? this.opticsKind,
    apertureMm: identical(apertureMm, _keep)
        ? this.apertureMm
        : apertureMm as double?,
    magnification: identical(magnification, _keep)
        ? this.magnification
        : magnification as double?,
    focalLengthMm: identical(focalLengthMm, _keep)
        ? this.focalLengthMm
        : focalLengthMm as double?,
    lightLossMag: lightLossMag ?? this.lightLossMag,
    eyepieceFocalLengthsMm:
        eyepieceFocalLengthsMm ?? this.eyepieceFocalLengthsMm,
    camera: identical(camera, _keep) ? this.camera : camera as CameraSpec?,
    hasEquatorialMount: hasEquatorialMount ?? this.hasEquatorialMount,
    hasGuider: hasGuider ?? this.hasGuider,
    filters: filters ?? this.filters,
    spectrograph: spectrograph ?? this.spectrograph,
  );

  Map<String, Object> toJson() {
    final List<String> sortedFilters = <String>[
      for (final ObservingFilter f in ObservingFilter.values)
        if (filters.contains(f)) f.name,
    ];
    return <String, Object>{
      'id': id,
      'name': name,
      'opticsKind': opticsKind.name,
      'apertureMm': ?apertureMm,
      'magnification': ?magnification,
      'focalLengthMm': ?focalLengthMm,
      'lightLossMag': lightLossMag,
      if (eyepieceFocalLengthsMm.isNotEmpty)
        'eyepiecesMm': eyepieceFocalLengthsMm,
      if (camera != null) 'camera': camera!.toJson(),
      if (hasEquatorialMount) 'hasEquatorialMount': true,
      if (hasGuider) 'hasGuider': true,
      if (sortedFilters.isNotEmpty) 'filters': sortedFilters,
      if (spectrograph != SpectrographKind.none)
        'spectrograph': spectrograph.name,
    };
  }

  @override
  bool operator ==(Object other) {
    if (other is! EquipmentProfile) {
      return false;
    }
    if (other.id != id ||
        other.name != name ||
        other.opticsKind != opticsKind ||
        other.apertureMm != apertureMm ||
        other.magnification != magnification ||
        other.focalLengthMm != focalLengthMm ||
        other.lightLossMag != lightLossMag ||
        other.camera != camera ||
        other.hasEquatorialMount != hasEquatorialMount ||
        other.hasGuider != hasGuider ||
        other.spectrograph != spectrograph) {
      return false;
    }
    if (other.eyepieceFocalLengthsMm.length != eyepieceFocalLengthsMm.length) {
      return false;
    }
    for (int i = 0; i < eyepieceFocalLengthsMm.length; i++) {
      if (other.eyepieceFocalLengthsMm[i] != eyepieceFocalLengthsMm[i]) {
        return false;
      }
    }
    if (other.filters.length != filters.length ||
        !other.filters.containsAll(filters)) {
      return false;
    }
    return true;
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
    Object.hashAll(eyepieceFocalLengthsMm),
    camera,
    hasEquatorialMount,
    hasGuider,
    Object.hashAllUnordered(filters),
    spectrograph,
  );

  @override
  String toString() =>
      'EquipmentProfile($id, $name, ${opticsKind.name}, ap=$apertureMm)';
}

/// The user's saved equipment profiles, active selection, experience level,
/// and setup wizard status. Immutable; every change returns a new book.
class EquipmentBook {
  EquipmentBook({
    List<EquipmentProfile> profiles = const <EquipmentProfile>[],
    String? selectedId,
    this.experienceLevel = ExperienceLevel.beginner,
    this.setupCompleted = false,
  }) : profiles = List<EquipmentProfile>.unmodifiable(profiles),
       selectedId = profiles.any((EquipmentProfile p) => p.id == selectedId)
           ? selectedId
           : (profiles.isEmpty ? null : profiles.first.id) {
    final Set<String> ids = <String>{};
    for (final EquipmentProfile p in profiles) {
      if (!ids.add(p.id)) {
        throw ArgumentError('duplicate equipment id ${p.id}');
      }
    }
  }

  /// Throws [FormatException] if [source] is not a valid book.
  factory EquipmentBook.parse(String source) {
    final Object? json = jsonDecode(source);
    if (json is! Map<String, Object?>) {
      throw const FormatException('equipment book is not an object');
    }
    final Object? version = json['formatVersion'];
    if (version is! int || version < 1 || version > formatVersion) {
      throw FormatException('unsupported equipment book version $version');
    }
    final Object? list = json['profiles'];
    final Object? selected = json['selected'];
    if (list is! List<Object?> || (selected != null && selected is! String)) {
      throw const FormatException('equipment book fields are mistyped');
    }
    final Object? rawExp = json['experienceLevel'];
    final ExperienceLevel experienceLevel;
    if (rawExp == null) {
      experienceLevel = ExperienceLevel.beginner;
    } else if (rawExp is String) {
      experienceLevel = _parseEnum(
        ExperienceLevel.values,
        rawExp,
        'experienceLevel',
      );
    } else {
      throw const FormatException('equipment book experienceLevel is mistyped');
    }
    final Object? rawSetup = json['setupCompleted'];
    if (rawSetup != null && rawSetup is! bool) {
      throw const FormatException('equipment book setupCompleted is mistyped');
    }
    final List<EquipmentProfile> profiles = <EquipmentProfile>[
      for (final Object? item in list) EquipmentProfile.fromJson(item),
    ];
    final Set<String> ids = <String>{
      for (final EquipmentProfile p in profiles) p.id,
    };
    if (ids.length != profiles.length) {
      throw const FormatException('equipment book has duplicate ids');
    }
    return EquipmentBook(
      profiles: profiles,
      selectedId: selected as String?,
      experienceLevel: experienceLevel,
      setupCompleted: (rawSetup as bool?) ?? false,
    );
  }

  /// Version written by [toJsonString]; [EquipmentBook.parse] refuses newer
  /// files rather than dropping fields it does not know.
  static const int formatVersion = 1;

  final List<EquipmentProfile> profiles;
  final String? selectedId;
  final ExperienceLevel experienceLevel;
  final bool setupCompleted;

  EquipmentProfile? get selected {
    for (final EquipmentProfile p in profiles) {
      if (p.id == selectedId) {
        return p;
      }
    }
    return null;
  }

  /// The active [Instrument] for scoring, falling back to naked eye when no
  /// profile is saved yet.
  Instrument get activeInstrument =>
      selected?.toInstrument() ?? const Instrument.nakedEye();

  EquipmentProfile? byId(String id) {
    for (final EquipmentProfile p in profiles) {
      if (p.id == id) {
        return p;
      }
    }
    return null;
  }

  EquipmentBook put(EquipmentProfile profile, {bool select = false}) {
    final bool exists = byId(profile.id) != null;
    return EquipmentBook(
      profiles: exists
          ? <EquipmentProfile>[
              for (final EquipmentProfile p in profiles)
                p.id == profile.id ? profile : p,
            ]
          : <EquipmentProfile>[...profiles, profile],
      selectedId: select ? profile.id : selectedId,
      experienceLevel: experienceLevel,
      setupCompleted: setupCompleted,
    );
  }

  EquipmentBook remove(String id) => EquipmentBook(
    profiles: <EquipmentProfile>[
      for (final EquipmentProfile p in profiles)
        if (p.id != id) p,
    ],
    selectedId: selectedId == id ? null : selectedId,
    experienceLevel: experienceLevel,
    setupCompleted: setupCompleted,
  );

  EquipmentBook select(String id) {
    if (byId(id) == null) {
      throw ArgumentError('no equipment with id $id');
    }
    return EquipmentBook(
      profiles: profiles,
      selectedId: id,
      experienceLevel: experienceLevel,
      setupCompleted: setupCompleted,
    );
  }

  EquipmentBook withExperienceLevel(ExperienceLevel level) => EquipmentBook(
    profiles: profiles,
    selectedId: selectedId,
    experienceLevel: level,
    setupCompleted: setupCompleted,
  );

  EquipmentBook withSetupCompleted({bool completed = true}) => EquipmentBook(
    profiles: profiles,
    selectedId: selectedId,
    experienceLevel: experienceLevel,
    setupCompleted: completed,
  );

  String toJsonString() => const JsonEncoder.withIndent('  ')
      .convert(<String, Object?>{
        'formatVersion': formatVersion,
        'selected': selectedId,
        'experienceLevel': experienceLevel.name,
        'setupCompleted': setupCompleted,
        'profiles': <Object>[
          for (final EquipmentProfile p in profiles) p.toJson(),
        ],
      });
}

T _parseEnum<T extends Enum>(List<T> values, String name, String field) {
  for (final T v in values) {
    if (v.name == name) {
      return v;
    }
  }
  throw FormatException('unknown $field "$name"');
}
