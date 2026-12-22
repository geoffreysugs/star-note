/// Which lunar landmarks are near the day/night line, where their shadows are
/// long and they are easiest to make out.
library;

import 'dart:math' as math;

import 'astro_engine.dart';
import 'planet_details.dart';
import 'types.dart';

const double _d2r = math.pi / 180;

/// A named feature from the IAU/USGS Gazetteer of Planetary Nomenclature,
/// https://planetarynames.wr.usgs.gov/ (read 2026-12-22). Centre coordinates
/// are planetographic degrees, east positive; [gazetteerId] is the number in
/// `https://planetarynames.wr.usgs.gov/Feature/<id>`.
class MoonFeature {
  const MoonFeature(
    this.name,
    this.zhName,
    this.latDeg,
    this.lonDeg,
    this.diameterKm,
    this.gazetteerId,
  );

  /// The IAU name, as printed on Moon maps.
  final String name;

  /// Usual Traditional Chinese name, as listed by Chinese Wikipedia
  /// (sources in `tool/content/sky_notes_sources.md`).
  final String zhName;
  final double latDeg;
  final double lonDeg;
  final int diameterKm;
  final int gazetteerId;
}

const List<MoonFeature> moonFeatures = <MoonFeature>[
  MoonFeature('Aristarchus', '阿里斯塔克斯環形山', 23.73, -47.49, 40, 380),
  MoonFeature('Aristoteles', '亞里斯多德環形山', 50.24, 17.32, 88, 382),
  MoonFeature('Archimedes', '阿基米德環形山', 29.72, -3.99, 81, 350),
  MoonFeature('Albategnius', '巴塔尼環形山', -11.24, 4.01, 131, 162),
  MoonFeature('Alphonsus', '阿方索環形山', -13.39, -2.85, 111, 206),
  MoonFeature('Arzachel', '阿爾扎赫爾環形山', -18.26, -1.93, 97, 412),
  MoonFeature('Atlas', '阿特拉斯環形山', 46.74, 44.38, 88, 458),
  MoonFeature('Bullialdus', '布利奧環形山', -20.75, -22.26, 61, 917),
  MoonFeature('Catharina', '凱薩琳環形山', -17.98, 23.55, 99, 1076),
  MoonFeature('Clavius', '克拉維斯環形山', -58.62, -14.73, 231, 1236),
  MoonFeature('Copernicus', '哥白尼環形山', 9.62, -20.08, 96, 1296),
  MoonFeature('Cyrillus', '西里爾環形山', -13.29, 24.07, 98, 1372),
  MoonFeature('Eratosthenes', '厄拉多塞環形山', 14.47, -11.32, 59, 1820),
  MoonFeature('Eudoxus', '歐多克索斯環形山', 44.27, 16.23, 70, 1863),
  MoonFeature('Gassendi', '伽桑狄環形山', -17.55, -39.96, 111, 2111),
  MoonFeature('Grimaldi', '格里馬爾迪環形山', -5.38, -68.36, 173, 2252),
  MoonFeature('Hercules', '赫拉克勒斯環形山', 46.82, 39.21, 68, 2467),
  MoonFeature('Janssen', '讓桑環形山', -44.96, 40.82, 201, 2800),
  MoonFeature('Kepler', '克卜勒環形山', 8.12, -38.01, 29, 2990),
  MoonFeature('Langrenus', '朗倫環形山', -8.86, 61.04, 132, 3273),
  MoonFeature('Longomontanus', '隆哥蒙塔努斯環形山', -49.55, -21.88, 146, 3465),
  MoonFeature('Maurolycus', '馬若利科環形山', -41.77, 13.92, 115, 3760),
  MoonFeature('Montes Alpes', '阿爾卑斯山脈', 48.17, -0.55, 334, 4003),
  MoonFeature('Montes Apenninus', '亞平寧山脈', 19.87, 0.03, 600, 4004),
  MoonFeature('Petavius', '培特威物斯環形山', -25.39, 60.78, 184, 4668),
  MoonFeature('Piccolomini', '皮科洛米尼環形山', -29.70, 32.20, 88, 4721),
  MoonFeature('Plato', '柏拉圖環形山', 51.62, -9.38, 101, 4757),
  MoonFeature('Posidonius', '波希多尼環形山', 31.88, 29.99, 95, 4808),
  MoonFeature('Ptolemaeus', '托勒密環形山', -9.16, -1.84, 154, 4860),
  MoonFeature('Pythagoras', '畢達哥拉斯環形山', 63.68, -62.98, 145, 4886),
  MoonFeature('Schickard', '施卡德環形山', -44.38, -55.11, 212, 5368),
  MoonFeature('Theophilus', '西奧菲勒斯環形山', -11.45, 26.28, 99, 5965),
  MoonFeature('Tycho', '第谷環形山', -43.30, -11.22, 85, 6163),
];

/// The Moon's face at one moment: where the observer and the Sun are overhead.
class MoonFace {
  const MoonFace({
    required this.earthLatDeg,
    required this.earthLonDeg,
    required this.sunLatDeg,
    required this.sunLonDeg,
    required this._line,
    required this._pole,
    required this._spinDeg,
  });

  /// Selenographic point under the observer (libration included).
  final double earthLatDeg;

  /// East positive, -180..180.
  final double earthLonDeg;

  /// Selenographic point under the Sun.
  final double sunLatDeg;
  final double sunLonDeg;

  final Vector3 _line;
  final Vector3 _pole;
  final double _spinDeg;

  static MoonFace at(DateTime time, Observer observer) {
    final ({Vector3 vector, Duration lightTime}) moon = AstroEngine.bodyVector(
      Body.moon,
      time,
      observer,
    );
    final DateTime emitted = time.subtract(moon.lightTime);
    final RotationAxis axis = AstroEngine.rotationAxis(Body.moon, emitted);
    final Vector3 sun =
        AstroEngine.bodyVector(Body.sun, time, observer).vector - moon.vector;
    ({double latDeg, double lonDeg}) under(Vector3 v) {
      final ({double latDeg, double eastLonDeg}) c = bodyCoordinates(
        v,
        axis.north,
        axis.spinDeg,
      );
      return (latDeg: c.latDeg, lonDeg: (c.eastLonDeg + 180) % 360 - 180);
    }

    final ({double latDeg, double lonDeg}) e = under(-moon.vector);
    final ({double latDeg, double lonDeg}) s = under(sun);
    return MoonFace(
      earthLatDeg: e.latDeg,
      earthLonDeg: e.lonDeg,
      sunLatDeg: s.latDeg,
      sunLonDeg: s.lonDeg,
      line: moon.vector.unit,
      pole: axis.north,
      spinDeg: axis.spinDeg,
    );
  }

  /// Height of the Sun above the horizon of a spot on the Moon (degrees).
  double sunAltitudeDeg(double latDeg, double lonDeg) =>
      90 - _angleDeg(latDeg, lonDeg, sunLatDeg, sunLonDeg);

  /// Angle between a spot and the middle of the visible disc: 90° is the edge.
  double fromCentreDeg(double latDeg, double lonDeg) =>
      _angleDeg(latDeg, lonDeg, earthLatDeg, earthLonDeg);

  /// Where a spot appears on the disc, in Moon radii from its centre towards
  /// celestial east and north.
  ({double east, double north}) onSky(double latDeg, double lonDeg) {
    final ({Vector3 prime, Vector3 ninety}) f = bodyFrame(_pole, _spinDeg);
    final double la = latDeg * _d2r;
    final double lo = lonDeg * _d2r;
    final Vector3 p =
        f.prime * (math.cos(la) * math.cos(lo)) +
        f.ninety * (math.cos(la) * math.sin(lo)) +
        _pole * math.sin(la);
    final ({Vector3 east, Vector3 north}) sky = skyAxes(_line);
    return (east: p.dot(sky.east), north: p.dot(sky.north));
  }

  static double _angleDeg(double lat1, double lon1, double lat2, double lon2) {
    final double c =
        math.sin(lat1 * _d2r) * math.sin(lat2 * _d2r) +
        math.cos(lat1 * _d2r) *
            math.cos(lat2 * _d2r) *
            math.cos((lon1 - lon2) * _d2r);
    return math.acos(c.clamp(-1.0, 1.0)) / _d2r;
  }
}

/// A landmark worth looking at tonight.
class TerminatorFeature {
  const TerminatorFeature({
    required this.feature,
    required this.sunAltitudeDeg,
    required this.morning,
    required this.eastOfCentre,
    required this.northOfCentre,
  });

  final MoonFeature feature;

  /// Sun height at the feature: small means long shadows.
  final double sunAltitudeDeg;

  /// The Sun has just risen there (false: it is about to set).
  final bool morning;

  /// Position on the disc towards celestial east and north, in Moon radii.
  final double eastOfCentre;
  final double northOfCentre;
}

/// Highest Sun at which a feature still counts as near the terminator.
const double terminatorSunAltitudeDeg = 12;

/// Features closer to the edge than this are too foreshortened to suggest.
const double featureMaxFromCentreDeg = 65;

/// The features lit at a low angle and well turned towards the observer, the
/// lowest Sun first.
List<TerminatorFeature> featuresNearTerminator(MoonFace face, {int limit = 8}) {
  final List<TerminatorFeature> result = <TerminatorFeature>[];
  for (final MoonFeature f in moonFeatures) {
    final double h = face.sunAltitudeDeg(f.latDeg, f.lonDeg);
    if (h <= 0 || h > terminatorSunAltitudeDeg) continue;
    if (face.fromCentreDeg(f.latDeg, f.lonDeg) > featureMaxFromCentreDeg) {
      continue;
    }
    final ({double east, double north}) at = face.onSky(f.latDeg, f.lonDeg);
    result.add(
      TerminatorFeature(
        feature: f,
        sunAltitudeDeg: h,
        // The subsolar point moves west, so sunrise is where it is still east.
        morning: (face.sunLonDeg - f.lonDeg) % 360 < 180,
        eastOfCentre: at.east,
        northOfCentre: at.north,
      ),
    );
  }
  result.sort((a, b) => a.sunAltitudeDeg.compareTo(b.sunAltitudeDeg));
  return result.length > limit ? result.sublist(0, limit) : result;
}
