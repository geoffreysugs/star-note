import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/astro_engine.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/solar/solar_events.dart';

void main() {
  group('Solar eclipses & planetary transits (known reference events)', () {
    test('2026-08-12 total solar eclipse matches NASA/Espenak reference', () {
      // NASA Five Millennium Canon: 2026 Aug 12 Total Solar Eclipse,
      // greatest eclipse at 17:47:06 UTC, lat ≈ 65.2°N, lon ≈ -25.2°W.
      final GlobalSolarEclipse eclipse = AstroEngine.searchGlobalSolarEclipse(
        DateTime.utc(2026, 8),
      );

      expect(eclipse.kind, SolarEclipseKind.total);
      expect(eclipse.obscuration, closeTo(1.0, 1e-6));
      final int diffSec = eclipse.peak
          .difference(DateTime.utc(2026, 8, 12, 17, 47, 6))
          .inSeconds
          .abs();
      expect(diffSec, lessThan(120));
      expect(eclipse.latitudeDeg, closeTo(65.2, 1.5));
      expect(eclipse.longitudeDeg, closeTo(-25.2, 2.5));
    });

    test('2026-08-12 local total eclipse at Reykjavik matches published contact times and altitude', () {
      // Reference: timeanddate.com / NASA Five Millennium Canon local
      // circumstances for Reykjavik (64.1466°N, -21.9426°W) on 2026-08-12:
      // https://www.timeanddate.com/eclipse/in/iceland/reykjavik?iso=20260812
      // C1 = 16:47:11 UTC, C2 = 17:48:16 UTC, Max = 17:48:47 UTC (alt 24.5°),
      // C3 = 17:49:17 UTC, C4 = 18:47:40 UTC.
      const Observer reykjavik = Observer(
        latitudeDeg: 64.1466,
        longitudeDeg: -21.9426,
      );
      final LocalSolarEclipse local = AstroEngine.searchLocalSolarEclipse(
        reykjavik,
        DateTime.utc(2026, 8),
      );

      expect(local.isVisible, isTrue);
      expect(local.kind, SolarEclipseKind.total);
      expect(local.obscuration, closeTo(1.0, 1e-6));
      expect(local.centralBegin, isNotNull);
      expect(local.centralEnd, isNotNull);

      expect(
        local.partialBegin.time
            .difference(DateTime.utc(2026, 8, 12, 16, 47, 11))
            .inSeconds
            .abs(),
        lessThan(60),
      );
      expect(
        local.centralBegin!.time
            .difference(DateTime.utc(2026, 8, 12, 17, 48, 16))
            .inSeconds
            .abs(),
        lessThan(60),
      );
      expect(
        local.peak.time
            .difference(DateTime.utc(2026, 8, 12, 17, 48, 47))
            .inSeconds
            .abs(),
        lessThan(60),
      );
      expect(local.peak.sunAltitudeDeg, closeTo(24.5, 0.5));
      expect(
        local.centralEnd!.time
            .difference(DateTime.utc(2026, 8, 12, 17, 49, 17))
            .inSeconds
            .abs(),
        lessThan(60),
      );
      expect(
        local.partialEnd.time
            .difference(DateTime.utc(2026, 8, 12, 18, 47, 40))
            .inSeconds
            .abs(),
        lessThan(60),
      );
    });

    test('2026-08-12 local partial eclipse at Paris matches published circumstances', () {
      // Reference: timeanddate.com / NASA local circumstances for Paris
      // (48.857°N, 2.352°E) on 2026-08-12 (CEST = UTC+2):
      // https://www.timeanddate.com/eclipse/in/france/paris?iso=20260812
      // Partial only: C1 = 17:22:14 UTC, Max = 18:17:21 UTC (alt 7.7°,
      // ~92% obscuration), C4 = 19:09:28 UTC.
      const Observer paris = Observer(latitudeDeg: 48.857, longitudeDeg: 2.352);
      final LocalSolarEclipse local = AstroEngine.searchLocalSolarEclipse(
        paris,
        DateTime.utc(2026, 8),
      );

      expect(local.isVisible, isTrue);
      expect(local.kind, SolarEclipseKind.partial);
      expect(local.centralBegin, isNull);
      expect(local.centralEnd, isNull);
      expect(local.obscuration, closeTo(0.92, 0.03));
      expect(
        local.partialBegin.time
            .difference(DateTime.utc(2026, 8, 12, 17, 22, 14))
            .inSeconds
            .abs(),
        lessThan(60),
      );
      expect(
        local.peak.time
            .difference(DateTime.utc(2026, 8, 12, 18, 17, 21))
            .inSeconds
            .abs(),
        lessThan(60),
      );
      expect(local.peak.sunAltitudeDeg, closeTo(7.7, 0.5));
      expect(
        local.partialEnd.time
            .difference(DateTime.utc(2026, 8, 12, 19, 9, 28))
            .inSeconds
            .abs(),
        lessThan(60),
      );
    });

    test('2032-11-13 transit of Mercury and 2117-12-11 transit of Venus', () {
      // Reference: Mercury transit 2032 Nov 13, peak ~08:54 UTC.
      final PlanetaryTransit mercury = AstroEngine.searchTransit(
        Body.mercury,
        DateTime.utc(2026),
      );
      expect(mercury.body, Body.mercury);
      expect(mercury.start.isBefore(mercury.peak), isTrue);
      expect(mercury.peak.isBefore(mercury.finish), isTrue);
      expect(
        mercury.peak
            .difference(DateTime.utc(2032, 11, 13, 8, 54))
            .inMinutes
            .abs(),
        lessThan(10),
      );

      // Reference: Venus transit 2117 Dec 11, peak ~02:48 UTC.
      final PlanetaryTransit venus = AstroEngine.searchTransit(
        Body.venus,
        DateTime.utc(2026),
      );
      expect(venus.body, Body.venus);
      expect(
        venus.peak
            .difference(DateTime.utc(2117, 12, 11, 2, 48))
            .inMinutes
            .abs(),
        lessThan(15),
      );
    });

    test('searchTransit rejects non-inferior planets', () {
      expect(
        () => AstroEngine.searchTransit(Body.mars, DateTime.utc(2026)),
        throwsArgumentError,
      );
    });

    test('SolarEventsService.upcoming aggregates visible local eclipses, global eclipses, and sorted transits', () {
      const Observer taipei = Observer(
        latitudeDeg: 25.033,
        longitudeDeg: 121.565,
      );
      final SolarSpecialEvents events = SolarEventsService.upcoming(
        taipei,
        DateTime.utc(2026, 12, 14),
        maxLocalEclipses: 2,
      );

      expect(events.localEclipses, isNotEmpty);
      expect(
        events.localEclipses.every((LocalSolarEclipse e) => e.isVisible),
        isTrue,
      );
      expect(events.globalEclipses, hasLength(3));
      expect(events.transits, hasLength(2));
      expect(events.transits.first.body, Body.mercury);
      expect(events.transits.last.body, Body.venus);
      expect(
        events.transits.first.peak.isBefore(events.transits.last.peak),
        isTrue,
      );
    });
  });
}
