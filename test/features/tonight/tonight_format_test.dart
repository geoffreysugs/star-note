import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/time_span.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/plan/night_schedule.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/features/tonight/tonight_format.dart';
import 'package:star_note/l10n/generated/app_localizations_en.dart';
import 'package:star_note/l10n/generated/app_localizations_zh.dart';

void main() {
  final AppLocalizationsEn en = AppLocalizationsEn();
  final AppLocalizationsZhTw zhTw = AppLocalizationsZhTw();

  // Asia/Taipei is UTC+8 year-round: 11:00 UTC == 19:00 local.
  const String tz = 'Asia/Taipei';

  group('TonightFormat.visibleWindows', () {
    test('returns null when there are no visible spans', () {
      expect(TonightFormat.visibleWindows(const <TimeSpan>[], tz, en), isNull);
    });

    test('formats a single visible span in the observing time zone', () {
      final List<TimeSpan> spans = <TimeSpan>[
        TimeSpan(
          DateTime.utc(2026, 12, 14, 12, 30), // 20:30 local
          DateTime.utc(2026, 12, 14, 16, 45), // 00:45 local
        ),
      ];
      expect(TonightFormat.visibleWindows(spans, tz, en), '20:30–00:45');
      expect(TonightFormat.visibleWindows(spans, tz, zhTw), '20:30–00:45');
    });

    test(
      'lists two disjoint spans separately instead of merging first..last',
      () {
        final List<TimeSpan> spans = <TimeSpan>[
          TimeSpan(
            DateTime.utc(2026, 12, 14, 11), // 19:00 local
            DateTime.utc(2026, 12, 14, 12, 30), // 20:30 local
          ),
          TimeSpan(
            DateTime.utc(2026, 12, 14, 20), // 04:00 local
            DateTime.utc(2026, 12, 14, 21), // 05:00 local
          ),
        ];

        final String? enText = TonightFormat.visibleWindows(spans, tz, en);
        final String? zhText = TonightFormat.visibleWindows(spans, tz, zhTw);

        expect(enText, '19:00–20:30, 04:00–05:00');
        expect(enText, isNot('19:00–05:00'));
        expect(zhText, '19:00–20:30、04:00–05:00');
        expect(zhText, isNot('19:00–05:00'));
      },
    );

    test('truncates beyond maxSpans and appends omitted count', () {
      final List<TimeSpan> spans = <TimeSpan>[
        TimeSpan(
          DateTime.utc(2026, 12, 14, 11), // 19:00–20:00
          DateTime.utc(2026, 12, 14, 12),
        ),
        TimeSpan(
          DateTime.utc(2026, 12, 14, 15), // 23:00–00:00
          DateTime.utc(2026, 12, 14, 16),
        ),
        TimeSpan(
          DateTime.utc(2026, 12, 14, 20), // 04:00–05:00
          DateTime.utc(2026, 12, 14, 21),
        ),
      ];

      expect(
        TonightFormat.visibleWindows(spans, tz, en),
        '19:00–20:00, 23:00–00:00 (+1)',
      );
      expect(
        TonightFormat.visibleWindows(spans, tz, zhTw),
        '19:00–20:00、23:00–00:00（+1）',
      );
    });

    test(
      'retains span containing preferredInstant when more than maxSpans',
      () {
        final List<TimeSpan> spans = <TimeSpan>[
          TimeSpan(
            DateTime.utc(2026, 12, 14, 11), // 19:00–20:00
            DateTime.utc(2026, 12, 14, 12),
          ),
          TimeSpan(
            DateTime.utc(2026, 12, 14, 15), // 23:00–00:00
            DateTime.utc(2026, 12, 14, 16),
          ),
          TimeSpan(
            DateTime.utc(2026, 12, 14, 20), // 04:00–05:00
            DateTime.utc(2026, 12, 14, 21),
          ),
        ];
        final DateTime bestInThird = DateTime.utc(2026, 12, 14, 20, 30);

        expect(
          TonightFormat.visibleWindows(
            spans,
            tz,
            en,
            preferredInstant: bestInThird,
          ),
          '19:00–20:00, 04:00–05:00 (+1)',
        );
        expect(
          TonightFormat.visibleWindows(
            spans,
            tz,
            zhTw,
            preferredInstant: bestInThird,
          ),
          '19:00–20:00、04:00–05:00（+1）',
        );
        expect(
          TonightFormat.visibleWindows(
            spans,
            tz,
            en,
            preferredInstant: bestInThird,
            maxSpans: 1,
          ),
          '04:00–05:00 (+2)',
        );
      },
    );
  });

  group('TonightFormat target detail helpers', () {
    test('alternateName returns opposite language when both exist', () {
      const CatalogCandidate m42 = CatalogCandidate(
        id: 'NGC1976',
        designation: 'M42',
        englishName: 'Orion Nebula',
        chineseName: '獵戶座大星雲',
        category: TargetCategory.nebula,
        dsoType: 'HII',
      );
      expect(
        TonightFormat.alternateName(m42, const Locale('zh', 'TW')),
        'Orion Nebula',
      );
      expect(TonightFormat.alternateName(m42, const Locale('en')), '獵戶座大星雲');
      expect(
        TonightFormat.alternateName(
          CatalogCandidate.fromBody(Body.jupiter),
          const Locale('zh', 'TW'),
        ),
        isNull,
      );
    });

    test('objectTypeLabel maps OpenNGC codes and solar system bodies', () {
      expect(
        TonightFormat.objectTypeLabel(CatalogCandidate.fromBody(Body.moon), en),
        'Moon',
      );
      expect(
        TonightFormat.objectTypeLabel(
          CatalogCandidate.fromBody(Body.saturn),
          zhTw,
        ),
        '行星',
      );
      const CatalogCandidate gc = CatalogCandidate(
        id: 'NGC6205',
        designation: 'M13',
        category: TargetCategory.cluster,
        dsoType: 'GCl',
      );
      expect(TonightFormat.objectTypeLabel(gc, en), 'Globular cluster');
      expect(TonightFormat.objectTypeLabel(gc, zhTw), '球狀星團');
    });

    test('angularSize formats arcminutes, degrees, and Moon comparison', () {
      expect(
        TonightFormat.angularSize(const TargetPhotometry(magnitude: 1.0)),
        isNull,
      );
      expect(
        TonightFormat.angularSize(
          const TargetPhotometry(
            magnitude: 4.0,
            majorArcmin: 85,
            minorArcmin: 60,
          ),
        ),
        '1.4° × 1.0°',
      );
      expect(
        TonightFormat.angularSize(
          const TargetPhotometry(
            magnitude: 8.8,
            majorArcmin: 2.3,
            minorArcmin: 2.3,
          ),
        ),
        '2.3′',
      );
      expect(
        TonightFormat.angularSizeWithComparison(
          const TargetPhotometry(
            magnitude: 3.4,
            majorArcmin: 180,
            minorArcmin: 60,
          ),
          en,
        ),
        '3.0° × 1.0° (about 6.0× full Moon)',
      );
    });

    test('horizonEvents interpolates rise and set and detects circumpolar', () {
      final NightGrid grid = NightGrid(
        start: DateTime.utc(2026, 12, 14, 12),
        step: const Duration(hours: 1),
        count: 5,
      );

      // Rises halfway between 12:00 (-10°) and 13:00 (+10°), sets halfway between 15:00 (+10°) and 16:00 (-10°).
      final TargetTrack riseSet = TargetTrack(
        id: 'T1',
        scores: const <double>[0, 60, 80, 60, 0],
        positions: const <Horizontal>[
          Horizontal(90, -10),
          Horizontal(120, 10),
          Horizontal(180, 45),
          Horizontal(240, 10),
          Horizontal(270, -10),
        ],
      );
      final HorizonEvents ev = TonightFormat.horizonEvents(riseSet, grid);
      expect(ev.alwaysUp, isFalse);
      expect(ev.neverRises, isFalse);
      expect(ev.rise, DateTime.utc(2026, 12, 14, 12, 30));
      expect(ev.set, DateTime.utc(2026, 12, 14, 15, 30));

      // Circumpolar (always above 0°).
      final TargetTrack polar = TargetTrack(
        id: 'T2',
        scores: const <double>[70, 75, 80, 75, 70],
        positions: const <Horizontal>[
          Horizontal(0, 20),
          Horizontal(10, 25),
          Horizontal(0, 30),
          Horizontal(350, 25),
          Horizontal(0, 20),
        ],
      );
      final HorizonEvents polarEv = TonightFormat.horizonEvents(polar, grid);
      expect(polarEv.alwaysUp, isTrue);
      expect(polarEv.rise, isNull);
      expect(polarEv.set, isNull);
    });

    test(
      'hourlySamples extracts hourly stride and highlights best/scheduled',
      () {
        final DateTime start = DateTime.utc(2026, 12, 14, 12);
        final NightGrid grid = NightGrid(
          start: start,
          step: const Duration(minutes: 10),
          count: 19, // 3 hours
        );
        final List<Horizontal> positions = <Horizontal>[
          for (int i = 0; i < 19; i++)
            Horizontal(120 + i * 5.0, 10.0 + i * 2.0),
        ];
        final List<double> scores = <double>[
          for (int i = 0; i < 19; i++) 50.0 + i * 2.0,
        ];
        final PlannedTarget target = PlannedTarget(
          candidate: const CatalogCandidate(
            id: 'NGC1976',
            designation: 'M42',
            category: TargetCategory.nebula,
            dsoType: 'HII',
          ),
          raHours: 5.588,
          decDeg: -5.391,
          magnitude: 4.0,
          bestScore: 86,
          bestTime: DateTime.utc(2026, 12, 14, 14),
          bestPosition: positions[12],
          bestLimitingFactor: LimitingFactor.none,
          peakAltitudeDeg: 46,
          peakTime: DateTime.utc(2026, 12, 14, 15),
          visibleSpans: <TimeSpan>[
            TimeSpan(start, DateTime.utc(2026, 12, 14, 15)),
          ],
          track: TargetTrack(
            id: 'NGC1976',
            scores: scores,
            positions: positions,
          ),
        );

        final List<HourlySample> rows = TonightFormat.hourlySamples(
          target,
          grid,
        );
        expect(rows.length, 4); // 12:00, 13:00, 14:00, 15:00
        expect(rows[2].time, DateTime.utc(2026, 12, 14, 14));
        expect(rows[2].isHighlighted, isTrue);
        expect(rows[0].isHighlighted, isFalse);
        expect(rows[2].airmassValue, isNotNull);
      },
    );
  });
}
