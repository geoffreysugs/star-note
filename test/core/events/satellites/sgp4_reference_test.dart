import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/events/satellites/satellite_coords.dart';
import 'package:star_note/core/events/satellites/satellite_pass.dart';
import 'package:star_note/core/events/satellites/sgp4.dart';
import 'package:star_note/core/events/satellites/tle.dart';

void main() {
  final Map<String, Object?> fixture = jsonDecode(
    File('test/fixtures/satellites_reference.json').readAsStringSync(),
  ) as Map<String, Object?>;

  final Map<String, Observer> sites = <String, Observer>{};
  final Map<String, Object?> rawSites =
      fixture['sites']! as Map<String, Object?>;
  for (final MapEntry<String, Object?> entry in rawSites.entries) {
    final Map<String, Object?> s = entry.value! as Map<String, Object?>;
    sites[entry.key] = Observer(
      latitudeDeg: (s['lat_deg']! as num).toDouble(),
      longitudeDeg: (s['lon_deg']! as num).toDouble(),
      elevationM: (s['elev_m']! as num).toDouble(),
    );
  }

  final List<Map<String, Object?>> sgp4Cases =
      (fixture['sgp4_cases']! as List<Object?>).cast<Map<String, Object?>>();

  final Map<String, Tle> tlesByKey = <String, Tle>{};
  for (final Map<String, Object?> c in sgp4Cases) {
    tlesByKey[c['key']! as String] = TleParser.parse(
      c['line1']! as String,
      c['line2']! as String,
      name: c['name']! as String,
    );
  }

  group('SGP4 WGS72 reference (vs python-sgp4 Vallado)', () {
    test('epoch Julian Date and TEME state vectors match within 10 m', () {
      double worstPosKm = 0.0;
      double worstVelKmS = 0.0;

      for (final Map<String, Object?> c in sgp4Cases) {
        final String key = c['key']! as String;
        final Tle tle = tlesByKey[key]!;
        final double refJd = (c['jdsatepoch']! as num).toDouble();
        final double refJdF = (c['jdsatepochF']! as num).toDouble();
        final double jdDiffDays =
            ((tle.epochJd - refJd) + (tle.epochJdFrac - refJdF)).abs();
        expect(jdDiffDays, lessThan(1e-9), reason: '$key epoch JD mismatch');

        final Sgp4Propagator prop = Sgp4Propagator.fromTle(tle);
        expect(prop.initError, Sgp4Error.none, reason: '$key init error');

        final List<Map<String, Object?>> states =
            (c['states']! as List<Object?>).cast<Map<String, Object?>>();
        for (final Map<String, Object?> st in states) {
          final double tsince = (st['tsince_min']! as num).toDouble();
          final int refErr = (st['error']! as num).toInt();
          final Sgp4State got = prop.propagateTsince(tsince);
          expect(refErr, 0);
          expect(got.isValid, isTrue, reason: '$key t=$tsince');

          final List<num> refR = (st['r_km']! as List<Object?>).cast<num>();
          final List<num> refV = (st['v_km_s']! as List<Object?>).cast<num>();

          final double dr = math.sqrt(
            math.pow(got.xKm - refR[0].toDouble(), 2) +
                math.pow(got.yKm - refR[1].toDouble(), 2) +
                math.pow(got.zKm - refR[2].toDouble(), 2),
          );
          final double dv = math.sqrt(
            math.pow(got.vxKmS - refV[0].toDouble(), 2) +
                math.pow(got.vyKmS - refV[1].toDouble(), 2) +
                math.pow(got.vzKmS - refV[2].toDouble(), 2),
          );
          if (dr > worstPosKm) worstPosKm = dr;
          if (dv > worstVelKmS) worstVelKmS = dv;

          expect(
            dr,
            lessThan(0.01), // < 10 meters
            reason: '$key t=$tsince dr=${dr.toStringAsFixed(6)} km',
          );
          expect(
            dv,
            lessThan(1e-4), // < 0.1 m/s
            reason: '$key t=$tsince dv=${dv.toStringAsFixed(8)} km/s',
          );
        }
      }

      // Sanity check that we verified all 7 satellites including Vanguard 1 & low perigee.
      expect(sgp4Cases.length, 7);
      expect(worstPosKm, lessThan(0.01));
      expect(worstVelKmS, lessThan(1e-4));
    });
  });

  group('Topocentric look angles & sunlit (vs Skyfield)', () {
    test('azimuth, elevation, slant range and sunlit match Skyfield', () {
      final List<Map<String, Object?>> topoCases =
          (fixture['topo_cases']! as List<Object?>)
              .cast<Map<String, Object?>>();
      expect(topoCases.length, 36);

      for (final Map<String, Object?> c in topoCases) {
        final Tle tle = tlesByKey[c['key']! as String]!;
        final Observer obs = sites[c['site']! as String]!;
        final DateTime utc = DateTime.parse(c['time_utc']! as String);

        final Sgp4Propagator prop = Sgp4Propagator.fromTle(tle);
        final Sgp4State state = prop.propagateUtc(utc);
        expect(state.isValid, isTrue);

        final TopocentricLookAngle look = SatelliteCoords.temeToTopocentric(
          state,
          obs,
          utc,
        );
        final double refAz = (c['az_deg']! as num).toDouble();
        final double refAlt = (c['alt_deg']! as num).toDouble();
        final double refRange = (c['range_km']! as num).toDouble();
        final bool refSunlit = c['sunlit']! as bool;

        double dAz = (look.azimuthDeg - refAz).abs();
        if (dAz > 180.0) dAz = 360.0 - dAz;
        final double dAlt = (look.elevationDeg - refAlt).abs();
        final double dRange = (look.rangeKm - refRange).abs();

        // GMST TEME->ECEF vs Skyfield full ITRS differs by < 0.08 deg.
        expect(
          dAlt,
          lessThan(0.15),
          reason: '${c['key']}@${c['site']} ${c['time_utc']} dAlt=$dAlt',
        );
        expect(
          dAz * math.cos(refAlt * math.pi / 180.0).abs(),
          lessThan(0.15),
          reason: '${c['key']}@${c['site']} ${c['time_utc']} dAz=$dAz',
        );
        expect(
          dRange,
          lessThan(2.0),
          reason: '${c['key']}@${c['site']} ${c['time_utc']} dRange=$dRange',
        );

        final bool gotSunlit = SatelliteCoords.isSatelliteSunlit(state, utc);
        expect(
          gotSunlit,
          refSunlit,
          reason: '${c['key']}@${c['site']} ${c['time_utc']} sunlit mismatch',
        );
      }
    });
  });

  group('Satellite pass prediction (vs Skyfield find_events)', () {
    test('rise, culmination, set times and max elevation match Skyfield', () {
      final List<Map<String, Object?>> passCases =
          (fixture['pass_cases']! as List<Object?>)
              .cast<Map<String, Object?>>();

      int matchedCount = 0;
      for (final Map<String, Object?> c in passCases) {
        final Tle tle = tlesByKey[c['key']! as String]!;
        final Observer obs = sites[c['site']! as String]!;
        final DateTime fromUtc = DateTime.parse(c['from_utc']! as String);
        final int days = (c['days']! as num).toInt();
        final double minAlt = (c['min_alt_deg']! as num).toDouble();
        final List<Map<String, Object?>> refPasses =
            (c['passes']! as List<Object?>).cast<Map<String, Object?>>();

        final List<SatellitePass> gotPasses =
            SatellitePassPredictor.predictPasses(
              tle,
              obs,
              fromUtc,
              horizon: Duration(days: days),
              minElevationDeg: minAlt,
              visibleOnly: false,
            );

        expect(
          gotPasses.length,
          refPasses.length,
          reason: '${c['key']}@${c['site']} pass count mismatch',
        );

        for (int i = 0; i < refPasses.length; i++) {
          final Map<String, Object?> ref = refPasses[i];
          final SatellitePass got = gotPasses[i];

          final DateTime refRise = DateTime.parse(ref['rise_utc']! as String);
          final DateTime refMax = DateTime.parse(ref['max_utc']! as String);
          final DateTime refSet = DateTime.parse(ref['set_utc']! as String);
          final double refMaxAlt = (ref['max_alt_deg']! as num).toDouble();

          expect(
            got.riseTimeUtc.difference(refRise).inSeconds.abs(),
            lessThanOrEqualTo(10),
            reason: '${c['key']}@${c['site']} #$i rise mismatch',
          );
          expect(
            got.maxTimeUtc.difference(refMax).inSeconds.abs(),
            lessThanOrEqualTo(10),
            reason: '${c['key']}@${c['site']} #$i max time mismatch',
          );
          expect(
            got.setTimeUtc.difference(refSet).inSeconds.abs(),
            lessThanOrEqualTo(10),
            reason: '${c['key']}@${c['site']} #$i set mismatch',
          );
          expect(
            (got.maxElevationDeg - refMaxAlt).abs(),
            lessThan(0.2),
            reason: '${c['key']}@${c['site']} #$i max alt mismatch',
          );
          matchedCount += 1;
        }
      }

      expect(matchedCount, 50);
    });
  });
}
