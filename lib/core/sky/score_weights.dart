import 'dart:convert';

/// How strongly each part of the observability score counts. Each value is an
/// exponent on that part's 0..1 factor: 1 is the normal model, 0 ignores the
/// part, 2 counts it twice. See docs/data/SCORING.md section 7.
class ScoreWeights {
  ScoreWeights({
    double altitude = 1,
    double skyBrightness = 1,
    double equipment = 1,
    double weather = 1,
    double difficulty = 0,
  }) : altitude = _clamp(altitude, 1),
       skyBrightness = _clamp(skyBrightness, 1),
       equipment = _clamp(equipment, 1),
       weather = _clamp(weather, 1),
       difficulty = _clamp(difficulty, 0);

  const ScoreWeights._standard()
    : altitude = 1,
      skyBrightness = 1,
      equipment = 1,
      weather = 1,
      difficulty = 0;

  static const ScoreWeights standard = ScoreWeights._standard();

  static const double min = 0;
  static const double max = 2;

  /// Altitude and air mass.
  final double altitude;

  /// Light pollution, moonlight and twilight.
  final double skyBrightness;

  /// What the instrument can show under an ideal sky.
  final double equipment;

  final double weather;

  /// Preference for easy targets; off (0) by default.
  final double difficulty;

  bool get isDefault => this == standard;

  static double _clamp(double v, double fallback) =>
      v.isFinite ? v.clamp(min, max).toDouble() : fallback;

  ScoreWeights copyWith({
    double? altitude,
    double? skyBrightness,
    double? equipment,
    double? weather,
    double? difficulty,
  }) => ScoreWeights(
    altitude: altitude ?? this.altitude,
    skyBrightness: skyBrightness ?? this.skyBrightness,
    equipment: equipment ?? this.equipment,
    weather: weather ?? this.weather,
    difficulty: difficulty ?? this.difficulty,
  );

  String toJsonString() => jsonEncode(<String, double>{
    'altitude': altitude,
    'skyBrightness': skyBrightness,
    'equipment': equipment,
    'weather': weather,
    'difficulty': difficulty,
  });

  /// Reads [toJsonString]. Anything unreadable gives [standard].
  static ScoreWeights parse(String? source) {
    if (source == null) return standard;
    try {
      final Object? json = jsonDecode(source);
      if (json is! Map<String, Object?>) return standard;
      double read(String key, double fallback) {
        final Object? v = json[key];
        return v is num ? v.toDouble() : fallback;
      }

      return ScoreWeights(
        altitude: read('altitude', 1),
        skyBrightness: read('skyBrightness', 1),
        equipment: read('equipment', 1),
        weather: read('weather', 1),
        difficulty: read('difficulty', 0),
      );
    } on FormatException {
      return standard;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is ScoreWeights &&
      other.altitude == altitude &&
      other.skyBrightness == skyBrightness &&
      other.equipment == equipment &&
      other.weather == weather &&
      other.difficulty == difficulty;

  @override
  int get hashCode =>
      Object.hash(altitude, skyBrightness, equipment, weather, difficulty);

  @override
  String toString() => 'ScoreWeights(${toJsonString()})';
}
