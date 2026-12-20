import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/events/events.dart';

void main() {
  final Map<String, dynamic> fixture = jsonDecode(
    File('test/fixtures/events_reference.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  final Map<String, Observer> sites = <String, Observer>{
    for (final MapEntry<String, dynamic> e
        in (fixture['sites'] as Map<String, dynamic>).entries)
      e.key: () {
        final Map<String, dynamic> m = e.value as Map<String, dynamic>;
        return Observer(
          latitudeDeg: (m['lat'] as num).toDouble(),
          longitudeDeg: (m['lon'] as num).toDouble(),
          elevationM: (m['elev'] as num).toDouble(),
        );
      }(),
  };

  Body parseBody(String name) =>
      Body.values.firstWhere((Body b) => b.name == name);

  test('oppositions match Skyfield + DE421 within 20 min (light-time convention) and 0.001 AU', () {
    final List<dynamic> refs = fixture['oppositions'] as List<dynamic>;
    expect(refs, isNotEmpty);

    final List<OppositionEvent> computed = OppositionCalculator.search(
      DateTime.utc(2026),
      DateTime.utc(2028),
    );
    expect(computed.length, refs.length);

    for (final dynamic raw in refs) {
      final Map<String, dynamic> r = raw as Map<String, dynamic>;
      final Body body = parseBody(r['body'] as String);
      final DateTime refTime = DateTime.parse(r['time'] as String);
      final double refDist = (r['distance_au'] as num).toDouble();

      final OppositionEvent match = computed.firstWhere(
        (OppositionEvent e) =>
            e.body == body && e.timeUtc.difference(refTime).abs().inHours < 24,
      );
      // Astronomy Engine solves heliocentric geometric longitude = 0°, whereas
      // Skyfield solves geocentric apparent longitude = 180° (light-time
      // shifts Jupiter by ~12.6 min).
      final double dtMin =
          match.timeUtc.difference(refTime).abs().inMilliseconds / 60000.0;
      expect(
        dtMin,
        lessThan(20.0),
        reason: '${body.name} opposition time diff ${dtMin}m',
      );
      expect(
        (match.distanceAu - refDist).abs(),
        lessThan(0.001),
        reason: '${body.name} opposition distance diff',
      );
    }
  });

  test(
    'greatest elongations match Skyfield + DE421 in time, side, and angle',
    () {
      final List<dynamic> refs = fixture['max_elongations'] as List<dynamic>;
      expect(refs, isNotEmpty);

      final Observer taipei = sites['taipei']!;
      final List<MaxElongationEvent> computed = MaxElongationCalculator.search(
        taipei,
        DateTime.utc(2026),
        DateTime.utc(2027, 7),
      );
      expect(computed.length, refs.length);

      for (final dynamic raw in refs) {
        final Map<String, dynamic> r = raw as Map<String, dynamic>;
        final Body body = parseBody(r['body'] as String);
        final DateTime refTime = DateTime.parse(r['time'] as String);
        final ElongationSide refSide = r['side'] == 'eastern'
            ? ElongationSide.eastern
            : ElongationSide.western;
        final double refAngle = (r['elongation_deg'] as num).toDouble();

        final MaxElongationEvent match = computed.firstWhere(
          (MaxElongationEvent e) =>
              e.body == body &&
              e.timeUtc.difference(refTime).abs().inHours < 24,
        );
        expect(match.side, refSide);
        // Elongation curve is very flat near maximum; 10 minutes is < 0.001°.
        final double dtMin =
            match.timeUtc.difference(refTime).abs().inSeconds / 60.0;
        expect(
          dtMin,
          lessThan(10.0),
          reason: '${body.name} max elongation time diff ${dtMin}m',
        );
        expect(
          (match.elongationDeg - refAngle).abs(),
          lessThan(0.02),
          reason: '${body.name} elongation angle diff',
        );
      }
    },
  );

  test('meteor shower peak solar longitude times match Skyfield + DE421 within 15 min', () {
    final List<dynamic> refs = fixture['solar_longitudes'] as List<dynamic>;
    expect(refs, isNotEmpty);

    final Observer taipei = sites['taipei']!;
    final List<MeteorShowerEvent> computed = MeteorShowerCalculator.search(
      taipei,
      DateTime.utc(2026),
      DateTime.utc(2027),
    );

    for (final dynamic raw in refs) {
      final Map<String, dynamic> r = raw as Map<String, dynamic>;
      final String code = r['code'] as String;
      final DateTime refTime = DateTime.parse(r['time'] as String);
      final MeteorShowerEvent match = computed.firstWhere(
        (MeteorShowerEvent e) => e.shower.code == code,
      );
      // Astronomy_SearchSunLongitude solves apparent solar longitude of true
      // equinox of date (annual aberration ~20.5" + nutation up to +/-17.2"),
      // whereas Skyfield's astrometric J2000 reference omits both (~15 min
      // worst-case spread; missing the J2000->of-date precession shift would
      // cause a ~9 hour error).
      final double dtSec =
          match.peakUtc.difference(refTime).abs().inMilliseconds / 1000.0;
      expect(
        dtSec,
        lessThan(900.0),
        reason: '$code peak solar longitude diff ${dtSec}s',
      );
    }
  });

  test('lunar and planetary conjunctions match Skyfield + DE421 within tolerance', () {
    final List<dynamic> refs = fixture['conjunctions'] as List<dynamic>;
    expect(refs, isNotEmpty);

    final Observer taipei = sites['taipei']!;
    final List<ConjunctionEvent> lunar = ConjunctionCalculator.searchLunar(
      taipei,
      DateTime.utc(2026),
      DateTime.utc(2026, 4),
      minSunElongationDeg: 0.0,
      planets: const <Body>[Body.venus, Body.jupiter, Body.saturn],
    );
    final List<ConjunctionEvent> planetary =
        ConjunctionCalculator.searchPlanetary(
          taipei,
          DateTime.utc(2026),
          DateTime.utc(2026, 12, 31),
          minSunElongationDeg: 0.0,
          planets: const <Body>[
            Body.mercury,
            Body.venus,
            Body.mars,
            Body.jupiter,
            Body.saturn,
          ],
        );
    final List<ConjunctionEvent> all = <ConjunctionEvent>[
      ...lunar,
      ...planetary,
    ];

    for (final dynamic raw in refs) {
      final Map<String, dynamic> r = raw as Map<String, dynamic>;
      final Body primary = parseBody(r['primary'] as String);
      final Body secondary = parseBody(r['secondary'] as String);
      final DateTime refTime = DateTime.parse(r['time'] as String);
      final double refSep = (r['separation_deg'] as num).toDouble();

      final ConjunctionEvent match = all.firstWhere(
        (ConjunctionEvent e) =>
            e.primary == primary &&
            e.secondary == secondary &&
            e.closestApproachUtc.difference(refTime).abs().inHours < 6,
      );
      final double dtSec =
          match.closestApproachUtc.difference(refTime).abs().inMilliseconds /
          1000.0;
      final double maxDtSec = r['kind'] == 'lunar' ? 120.0 : 300.0;
      expect(
        dtSec,
        lessThan(maxDtSec),
        reason:
            '${primary.name}-${secondary.name} conjunction time diff ${dtSec}s',
      );
      expect(
        (match.separationDeg - refSep).abs(),
        lessThan(0.02),
        reason: '${primary.name}-${secondary.name} separation diff',
      );
    }
  });

  test(
    'topocentric lunar occultations match Skyfield + DE421 within 1 minute',
    () {
      final List<dynamic> refs = fixture['lunar_occultations'] as List<dynamic>;
      expect(refs, isNotEmpty);
      // Ensure high-proper-motion stars (e.g. Regulus HIP 49669, Tau Sgr HIP
      // 93864) are covered by the reference fixture.
      expect(
        refs.any((dynamic r) {
          final int hip = ((r as Map<String, dynamic>)['hip'] as num).toInt();
          final OccultationStar? s = BrightZodiacalStars.byHip(hip);
          return s != null &&
              (s.pmRaMasPerYr.abs() >= 200.0 || s.pmDecMasPerYr.abs() >= 200.0);
        }),
        isTrue,
      );

      final Map<String, List<LunarOccultationEvent>> bySite =
          <String, List<LunarOccultationEvent>>{};

      for (final dynamic raw in refs) {
        final Map<String, dynamic> r = raw as Map<String, dynamic>;
        final String siteName = r['site'] as String;
        final int hip = (r['hip'] as num).toInt();
        final DateTime refImm = DateTime.parse(r['immersion'] as String);
        final DateTime refMid = DateTime.parse(r['closest_approach'] as String);
        final DateTime refEm = DateTime.parse(r['emersion'] as String);
        final double refSepArcmin = (r['closest_separation_arcmin'] as num)
            .toDouble();
        final double refSdArcmin = (r['moon_semidiameter_arcmin'] as num)
            .toDouble();

        final List<LunarOccultationEvent> computed = bySite.putIfAbsent(
          siteName,
          () => LunarOccultationCalculator.search(
            sites[siteName]!,
            DateTime.utc(2026),
            DateTime.utc(2027),
          ),
        );

        final LunarOccultationEvent match = computed.firstWhere(
          (LunarOccultationEvent e) =>
              e.star.hip == hip &&
              e.closestApproachUtc.difference(refMid).abs().inHours < 2,
          orElse: () =>
              fail('Missing occultation of HIP $hip at $siteName near $refMid'),
        );

        // Near-grazing chords amplify small (~10") ephemeris differences into
        // slightly larger limb-contact timing shifts; closest approach is < 60s
        // and limb contacts are within 90s (120s for grazing chords).
        final int limbTolSec = match.isGrazing ? 120 : 90;
        expect(
          match.immersionUtc.difference(refImm).abs().inSeconds,
          lessThan(limbTolSec),
          reason: 'HIP $hip ($siteName) immersion diff',
        );
        expect(
          match.closestApproachUtc.difference(refMid).abs().inSeconds,
          lessThan(60),
          reason: 'HIP $hip ($siteName) closest approach diff',
        );
        expect(
          match.emersionUtc.difference(refEm).abs().inSeconds,
          lessThan(limbTolSec),
          reason: 'HIP $hip ($siteName) emersion diff',
        );
        expect(
          (match.closestSeparationArcmin - refSepArcmin).abs(),
          lessThan(0.25),
          reason: 'HIP $hip ($siteName) closest separation diff',
        );
        expect(
          (match.moonSemiDiameterArcmin - refSdArcmin).abs(),
          lessThan(0.05),
          reason: 'HIP $hip ($siteName) lunar semi-diameter diff',
        );
      }
    },
  );

  test('2026 lunar eclipses match NASA/Espenak published dates and kinds', () {
    // NASA Five Millennium Canon:
    // - 2026-03-03 Total Lunar Eclipse, greatest eclipse 11:33:46 UTC
    // - 2026-08-28 Partial Lunar Eclipse, greatest eclipse 04:12:50 UTC
    final Observer taipei = sites['taipei']!;
    final List<LunarEclipseEvent> eclipses = LunarEclipseCalculator.search(
      taipei,
      DateTime.utc(2026),
      DateTime.utc(2027),
    );
    expect(eclipses.length, 2);

    expect(eclipses[0].eclipse.kind, LunarEclipseKind.total);
    expect(
      eclipses[0].eclipse.peak
          .difference(DateTime.utc(2026, 3, 3, 11, 33, 46))
          .abs()
          .inMinutes,
      lessThan(3),
    );
    expect(eclipses[0].eclipse.obscuration, closeTo(1.0, 0.01));
    expect(eclipses[0].isVisible, isTrue);

    expect(eclipses[1].eclipse.kind, LunarEclipseKind.partial);
    expect(
      eclipses[1].eclipse.peak
          .difference(DateTime.utc(2026, 8, 28, 4, 12, 50))
          .abs()
          .inMinutes,
      lessThan(3),
    );
    expect(eclipses[1].eclipse.obscuration, greaterThan(0.9));
    // 04:13 UTC is 12:13 noon in Taipei -> Moon below horizon.
    expect(eclipses[1].isVisible, isFalse);
  });
}
