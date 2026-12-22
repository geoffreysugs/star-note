import 'dart:math' as math;

import 'types.dart';

/// Apparent size of a solar-system disc.
abstract final class ApparentDisc {
  static const double _kmPerAu = 149597870.7;

  /// Equatorial radii in km (IAU Working Group on Cartographic Coordinates,
  /// 2015 report). Saturn's is the globe, without the rings.
  static double? _radiusKm(Body body) => switch (body) {
    Body.moon => 1737.4,
    Body.mercury => 2440.53,
    Body.venus => 6051.8,
    Body.mars => 3396.19,
    Body.jupiter => 71492,
    Body.saturn => 60268,
    Body.uranus => 25559,
    Body.neptune => 24764,
    Body.pluto => 1188.3,
    Body.sun => null,
  };

  /// Equatorial angular diameter in arcseconds at [distanceAu], or `null` for
  /// the Sun, which this app never offers as a night target.
  static double? diameterArcsec(Body body, double distanceAu) {
    final double? radius = _radiusKm(body);
    if (radius == null || !distanceAu.isFinite || distanceAu <= 0) {
      return null;
    }
    return 2 * math.asin(radius / (distanceAu * _kmPerAu)) * 648000 / math.pi;
  }
}
