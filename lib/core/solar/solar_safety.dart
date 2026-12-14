import 'dart:convert' show JsonEncoder, jsonDecode, utf8;
import 'dart:io';

import '../equipment/equipment_profile.dart';

/// Certified solar filter kinds that may pass the solar safety gate.
///
/// Nighttime deep-sky filters (including [ObservingFilter.hAlpha]) are NOT
/// solar filters and MUST NEVER be added here.
const Set<ObservingFilter> certifiedSolarFilterKinds = <ObservingFilter>{
  ObservingFilter.solarWhiteLight,
  ObservingFilter.solarHAlpha,
  ObservingFilter.solarCaK,
};

/// Solar surface or atmospheric features observable with a specific certified
/// solar filter.
enum SolarFeatureKind {
  // White-light (photosphere)
  sunspots,
  faculae,
  granulation,
  limbDarkening,

  // H-alpha (chromosphere, 656.28 nm)
  prominences,
  filaments,
  plages,
  spicules,
  flares,

  // Calcium-K (lower chromosphere, 393.4 nm)
  chromosphericNetwork,
  calciumPlages,
  activeRegionBrightening,
}

/// One telescope solar observation target paired with the certified solar
/// filter required to observe it safely.
class SolarObservationTarget {
  const SolarObservationTarget({
    required this.feature,
    required this.requiredFilter,
    this.imagingOnly = false,
  });

  final SolarFeatureKind feature;
  final ObservingFilter requiredFilter;

  /// True when the feature's passband (e.g. Ca-K at 393.4 nm) is practically
  /// invisible to the human eye and/or the filter is intended for camera
  /// imaging rather than visual observing.
  final bool imagingOnly;

  @override
  bool operator ==(Object other) =>
      other is SolarObservationTarget &&
      other.feature == feature &&
      other.requiredFilter == requiredFilter &&
      other.imagingOnly == imagingOnly;

  @override
  int get hashCode => Object.hash(feature, requiredFilter, imagingOnly);

  @override
  String toString() =>
      'SolarObservationTarget(${feature.name}, ${requiredFilter.name}, '
      'imagingOnly: $imagingOnly)';
}

/// Why telescope solar recommendations are blocked by [SolarSafetyGate].
enum SolarGateBlockReason {
  /// The user has not read and confirmed the solar safety notice.
  safetyNotAcknowledged,

  /// No equipment profile is selected.
  noEquipmentProfile,

  /// The active equipment profile does not declare any certified solar filter.
  noCertifiedSolarFilter,
}

/// Result of evaluating solar observing safety for an equipment setup and
/// safety-acknowledgement state.
class SolarSafetyAssessment {
  SolarSafetyAssessment({
    required this.safetyAcknowledged,
    required Set<ObservingFilter> certifiedSolarFilters,
    required this.hasUnsafeNightHAlphaOnly,
    required this.blockReason,
    required List<SolarObservationTarget> recommendedTargets,
  }) : certifiedSolarFilters = Set<ObservingFilter>.unmodifiable(
         certifiedSolarFilters,
       ),
       recommendedTargets = List<SolarObservationTarget>.unmodifiable(
         recommendedTargets,
       ) {
    // Hard invariant: never expose telescope targets when blocked.
    assert(
      allowsTelescopeRecommendations || this.recommendedTargets.isEmpty,
      'Solar telescope recommendations must be empty when blocked',
    );
  }

  final bool safetyAcknowledged;

  /// Certified solar filters present on the equipment profile.
  final Set<ObservingFilter> certifiedSolarFilters;

  /// True when the profile has a nighttime deep-sky H-alpha filter
  /// ([ObservingFilter.hAlpha]) but NO solar H-alpha filter
  /// ([ObservingFilter.solarHAlpha]), so the UI can explicitly warn against
  /// confusing the two.
  final bool hasUnsafeNightHAlphaOnly;

  /// Non-null whenever telescope recommendations are blocked.
  final SolarGateBlockReason? blockReason;

  /// Telescope observation targets matching [certifiedSolarFilters].
  /// Always empty when [allowsTelescopeRecommendations] is false.
  final List<SolarObservationTarget> recommendedTargets;

  bool get hasCertifiedSolarFilter => certifiedSolarFilters.isNotEmpty;

  bool get allowsTelescopeRecommendations => blockReason == null;
}

/// Enforces Star Note's solar safety gate (PROJECT_PLAN §4.5, AGENTS.md #13).
///
/// Telescope solar observing recommendations are NEVER returned unless:
/// 1. The user has acknowledged the current solar safety notice, AND
/// 2. The active [EquipmentProfile] explicitly declares at least one certified
///    solar filter ([ObservingFilter.solarWhiteLight],
///    [ObservingFilter.solarHAlpha], or [ObservingFilter.solarCaK]).
abstract final class SolarSafetyGate {
  /// Maps a single certified solar filter to its observable solar features.
  ///
  /// Returns an empty list for any non-solar filter (including nighttime
  /// [ObservingFilter.hAlpha]).
  static List<SolarObservationTarget> targetsForFilter(ObservingFilter filter) {
    return switch (filter) {
      ObservingFilter.solarWhiteLight => const <SolarObservationTarget>[
        SolarObservationTarget(
          feature: SolarFeatureKind.sunspots,
          requiredFilter: ObservingFilter.solarWhiteLight,
        ),
        SolarObservationTarget(
          feature: SolarFeatureKind.faculae,
          requiredFilter: ObservingFilter.solarWhiteLight,
        ),
        SolarObservationTarget(
          feature: SolarFeatureKind.granulation,
          requiredFilter: ObservingFilter.solarWhiteLight,
        ),
        SolarObservationTarget(
          feature: SolarFeatureKind.limbDarkening,
          requiredFilter: ObservingFilter.solarWhiteLight,
        ),
      ],
      ObservingFilter.solarHAlpha => const <SolarObservationTarget>[
        SolarObservationTarget(
          feature: SolarFeatureKind.prominences,
          requiredFilter: ObservingFilter.solarHAlpha,
        ),
        SolarObservationTarget(
          feature: SolarFeatureKind.filaments,
          requiredFilter: ObservingFilter.solarHAlpha,
        ),
        SolarObservationTarget(
          feature: SolarFeatureKind.plages,
          requiredFilter: ObservingFilter.solarHAlpha,
        ),
        SolarObservationTarget(
          feature: SolarFeatureKind.spicules,
          requiredFilter: ObservingFilter.solarHAlpha,
        ),
        SolarObservationTarget(
          feature: SolarFeatureKind.flares,
          requiredFilter: ObservingFilter.solarHAlpha,
        ),
      ],
      ObservingFilter.solarCaK => const <SolarObservationTarget>[
        SolarObservationTarget(
          feature: SolarFeatureKind.chromosphericNetwork,
          requiredFilter: ObservingFilter.solarCaK,
          imagingOnly: true,
        ),
        SolarObservationTarget(
          feature: SolarFeatureKind.calciumPlages,
          requiredFilter: ObservingFilter.solarCaK,
          imagingOnly: true,
        ),
        SolarObservationTarget(
          feature: SolarFeatureKind.activeRegionBrightening,
          requiredFilter: ObservingFilter.solarCaK,
          imagingOnly: true,
        ),
      ],
      _ => const <SolarObservationTarget>[],
    };
  }

  /// Evaluates whether telescope solar recommendations may be shown.
  static SolarSafetyAssessment evaluate({
    required EquipmentProfile? profile,
    required bool safetyAcknowledged,
  }) {
    final Set<ObservingFilter> filters = profile == null
        ? const <ObservingFilter>{}
        : profile.filters
              .where(
                (ObservingFilter f) => certifiedSolarFilterKinds.contains(f),
              )
              .toSet();

    final bool hasUnsafeNightHAlphaOnly =
        profile != null &&
        profile.filters.contains(ObservingFilter.hAlpha) &&
        !filters.contains(ObservingFilter.solarHAlpha);

    if (!safetyAcknowledged) {
      return SolarSafetyAssessment(
        safetyAcknowledged: false,
        certifiedSolarFilters: filters,
        hasUnsafeNightHAlphaOnly: hasUnsafeNightHAlphaOnly,
        blockReason: SolarGateBlockReason.safetyNotAcknowledged,
        recommendedTargets: const <SolarObservationTarget>[],
      );
    }

    if (profile == null) {
      return SolarSafetyAssessment(
        safetyAcknowledged: true,
        certifiedSolarFilters: const <ObservingFilter>{},
        hasUnsafeNightHAlphaOnly: false,
        blockReason: SolarGateBlockReason.noEquipmentProfile,
        recommendedTargets: const <SolarObservationTarget>[],
      );
    }

    if (filters.isEmpty) {
      return SolarSafetyAssessment(
        safetyAcknowledged: true,
        certifiedSolarFilters: const <ObservingFilter>{},
        hasUnsafeNightHAlphaOnly: hasUnsafeNightHAlphaOnly,
        blockReason: SolarGateBlockReason.noCertifiedSolarFilter,
        recommendedTargets: const <SolarObservationTarget>[],
      );
    }

    final List<SolarObservationTarget> targets = <SolarObservationTarget>[
      for (final ObservingFilter f in const <ObservingFilter>[
        ObservingFilter.solarWhiteLight,
        ObservingFilter.solarHAlpha,
        ObservingFilter.solarCaK,
      ])
        if (filters.contains(f)) ...targetsForFilter(f),
    ];

    return SolarSafetyAssessment(
      safetyAcknowledged: true,
      certifiedSolarFilters: filters,
      hasUnsafeNightHAlphaOnly: hasUnsafeNightHAlphaOnly,
      blockReason: null,
      recommendedTargets: targets,
    );
  }
}

/// Persisted record of the user's first-entry solar safety notice confirmation.
class SolarSafetyRecord {
  const SolarSafetyRecord({
    this.acknowledged = false,
    this.noticeVersion = 0,
    this.acknowledgedAtUtc,
  });

  /// Creates an acknowledged record for the current notice version.
  factory SolarSafetyRecord.confirm(DateTime nowUtc) => SolarSafetyRecord(
    acknowledged: true,
    noticeVersion: currentNoticeVersion,
    acknowledgedAtUtc: nowUtc.toUtc(),
  );

  /// Throws [FormatException] for malformed JSON or unsupported formatVersion.
  factory SolarSafetyRecord.parse(String source) {
    final Object? json = jsonDecode(source);
    if (json is! Map<String, Object?>) {
      throw const FormatException('solar safety record is not an object');
    }
    final Object? version = json['formatVersion'];
    if (version is! int || version < 1 || version > formatVersion) {
      throw FormatException('unsupported solar safety formatVersion $version');
    }
    final Object? ack = json['acknowledged'];
    final Object? noticeVer = json['noticeVersion'];
    final Object? at = json['acknowledgedAtUtc'];
    if (ack is! bool || noticeVer is! int || (at != null && at is! String)) {
      throw const FormatException('solar safety fields are mistyped');
    }
    DateTime? parsedAt;
    if (at is String) {
      parsedAt = DateTime.tryParse(at)?.toUtc();
      if (parsedAt == null) {
        throw const FormatException(
          'solar safety acknowledgedAtUtc is invalid',
        );
      }
    }
    return SolarSafetyRecord(
      acknowledged: ack,
      noticeVersion: noticeVer,
      acknowledgedAtUtc: parsedAt,
    );
  }

  static const int formatVersion = 1;

  /// Bump when the solar safety notice text changes materially so users must
  /// re-confirm the updated notice.
  static const int currentNoticeVersion = 1;

  final bool acknowledged;
  final int noticeVersion;
  final DateTime? acknowledgedAtUtc;

  /// True only when the user has acknowledged the current (or newer) version
  /// of the safety notice with a recorded timestamp.
  bool get isCurrentAcknowledged =>
      acknowledged &&
      noticeVersion >= currentNoticeVersion &&
      acknowledgedAtUtc != null;

  String toJsonString() =>
      const JsonEncoder.withIndent('  ').convert(<String, Object?>{
        'formatVersion': formatVersion,
        'acknowledged': acknowledged,
        'noticeVersion': noticeVersion,
        'acknowledgedAtUtc': acknowledgedAtUtc?.toUtc().toIso8601String(),
      });

  @override
  bool operator ==(Object other) =>
      other is SolarSafetyRecord &&
      other.acknowledged == acknowledged &&
      other.noticeVersion == noticeVersion &&
      other.acknowledgedAtUtc == acknowledgedAtUtc;

  @override
  int get hashCode =>
      Object.hash(acknowledged, noticeVersion, acknowledgedAtUtc);
}

/// Persists [SolarSafetyRecord] across app launches.
abstract interface class SolarSafetyStore {
  Future<SolarSafetyRecord> load();

  Future<void> save(SolarSafetyRecord record);

  Future<String?> setAsideUnreadable();
}

/// In-memory store for tests or fallback when no storage directory exists.
class MemorySolarSafetyStore implements SolarSafetyStore {
  MemorySolarSafetyStore([this.record = const SolarSafetyRecord()]);

  SolarSafetyRecord record;
  int saves = 0;

  @override
  Future<SolarSafetyRecord> load() async => record;

  @override
  Future<void> save(SolarSafetyRecord record) async {
    this.record = record;
    saves++;
  }

  @override
  Future<String?> setAsideUnreadable() async => null;
}

/// Persists [SolarSafetyRecord] atomically in `<directory>/solar_safety.json`.
class FileSolarSafetyStore implements SolarSafetyStore {
  FileSolarSafetyStore(this.directory);

  final Directory directory;

  static const String fileName = 'solar_safety.json';

  File get file => File('${directory.path}${Platform.pathSeparator}$fileName');

  @override
  Future<SolarSafetyRecord> load() async {
    final File f = file;
    if (!f.existsSync()) {
      return const SolarSafetyRecord();
    }
    final List<int> bytes = await f.readAsBytes();
    String text = utf8.decode(bytes);
    if (text.startsWith('\uFEFF')) {
      text = text.substring(1);
    }
    return SolarSafetyRecord.parse(text);
  }

  @override
  Future<void> save(SolarSafetyRecord record) async {
    await directory.create(recursive: true);
    final File tmp = File('${file.path}.tmp');
    await tmp.writeAsString(record.toJsonString(), flush: true);
    await tmp.rename(file.path);
  }

  @override
  Future<String?> setAsideUnreadable() async {
    final File f = file;
    if (!f.existsSync()) {
      return null;
    }
    final String stamp = DateTime.now()
        .toUtc()
        .toIso8601String()
        .replaceAll(RegExp('[^0-9]'), '')
        .substring(0, 14);
    final File moved = await f.rename('${f.path}.unreadable-$stamp');
    return moved.path;
  }
}
