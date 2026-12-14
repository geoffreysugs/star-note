/// Semantic version representation for Star Note release comparison.
///
/// Supports standard `major.minor.patch[-preRelease][+build]` strings (with an
/// optional leading `v`/`V`, e.g. `v1.2.0` from GitHub tags).
class AppVersion implements Comparable<AppVersion> {
  const AppVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.preRelease,
    this.buildNumber,
  }) : assert(major >= 0),
       assert(minor >= 0),
       assert(patch >= 0),
       assert(buildNumber == null || buildNumber >= 0);

  /// Current app version; kept in sync with `pubspec.yaml` (verified by test).
  static const String currentRaw = '1.0.0+1';

  /// Parsed current app version.
  static final AppVersion current = AppVersion.parse(currentRaw);

  static final RegExp _pattern = RegExp(
    r'^[vV]?(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?(?:\+([0-9A-Za-z.-]+))?$',
  );

  final int major;
  final int minor;
  final int patch;
  final String? preRelease;
  final int? buildNumber;

  /// Parses [raw] or throws [FormatException] if invalid.
  static AppVersion parse(String raw) {
    final AppVersion? parsed = tryParse(raw);
    if (parsed == null) {
      throw FormatException('Invalid semantic version: "$raw"');
    }
    return parsed;
  }

  /// Parses [raw], returning `null` if it is not a valid semantic version.
  static AppVersion? tryParse(String? raw) {
    if (raw == null) {
      return null;
    }
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final RegExpMatch? match = _pattern.firstMatch(trimmed);
    if (match == null) {
      return null;
    }
    final int? major = int.tryParse(match.group(1)!);
    final int? minor = int.tryParse(match.group(2)!);
    final int? patch = int.tryParse(match.group(3)!);
    if (major == null || minor == null || patch == null) {
      return null;
    }
    final String? pre = match.group(4);
    final String? buildRaw = match.group(5);
    int? buildNum;
    if (buildRaw != null) {
      // Only treat purely numeric build metadata as a comparable build number.
      buildNum = int.tryParse(buildRaw);
    }
    return AppVersion(
      major: major,
      minor: minor,
      patch: patch,
      preRelease: pre,
      buildNumber: buildNum,
    );
  }

  /// Whether this version represents a pre-release (e.g. `1.1.0-beta.1`).
  bool get isPreRelease => preRelease != null && preRelease!.isNotEmpty;

  /// Human-readable version without build suffix (e.g. `1.0.0`).
  String get displayString => preRelease == null
      ? '$major.$minor.$patch'
      : '$major.$minor.$patch-$preRelease';

  /// Full version including numeric build suffix when present (e.g. `1.0.0+1`).
  String get fullString =>
      buildNumber == null ? displayString : '$displayString+$buildNumber';

  /// Compares core version (`major.minor.patch`) and SemVer 2.0.0 pre-release
  /// precedence. Does not consider [buildNumber].
  int compareCoreTo(AppVersion other) {
    if (major != other.major) {
      return major.compareTo(other.major);
    }
    if (minor != other.minor) {
      return minor.compareTo(other.minor);
    }
    if (patch != other.patch) {
      return patch.compareTo(other.patch);
    }
    if (preRelease == other.preRelease) {
      return 0;
    }
    // Stable release has higher precedence than a pre-release of the same core.
    if (preRelease == null) {
      return 1;
    }
    if (other.preRelease == null) {
      return -1;
    }
    final List<String> aParts = preRelease!.split('.');
    final List<String> bParts = other.preRelease!.split('.');
    final int len = aParts.length < bParts.length
        ? aParts.length
        : bParts.length;
    for (int i = 0; i < len; i++) {
      final String a = aParts[i];
      final String b = bParts[i];
      if (a == b) {
        continue;
      }
      final int? aInt = int.tryParse(a);
      final int? bInt = int.tryParse(b);
      if (aInt != null && bInt != null) {
        return aInt.compareTo(bInt);
      }
      // Numeric identifiers always have lower precedence than non-numeric.
      if (aInt != null) {
        return -1;
      }
      if (bInt != null) {
        return 1;
      }
      return a.compareTo(b);
    }
    return aParts.length.compareTo(bParts.length);
  }

  /// Whether `this` (a remote release) is strictly newer than [installed].
  ///
  /// When core versions and pre-release tags match, a higher numeric
  /// [buildNumber] is considered newer only when both versions carry one
  /// (so a remote tag `1.0.0` without `+build` does not falsely trigger an
  /// update over installed `1.0.0+1`).
  bool isNewerThan(AppVersion installed) {
    final int core = compareCoreTo(installed);
    if (core != 0) {
      return core > 0;
    }
    if (buildNumber != null && installed.buildNumber != null) {
      return buildNumber! > installed.buildNumber!;
    }
    return false;
  }

  @override
  int compareTo(AppVersion other) {
    final int core = compareCoreTo(other);
    if (core != 0) {
      return core;
    }
    final int aBuild = buildNumber ?? 0;
    final int bBuild = other.buildNumber ?? 0;
    return aBuild.compareTo(bBuild);
  }

  @override
  bool operator ==(Object other) =>
      other is AppVersion &&
      other.major == major &&
      other.minor == minor &&
      other.patch == patch &&
      other.preRelease == preRelease &&
      other.buildNumber == buildNumber;

  @override
  int get hashCode => Object.hash(major, minor, patch, preRelease, buildNumber);

  @override
  String toString() => fullString;
}
