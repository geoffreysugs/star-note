import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/night.dart';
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

    test('nightTransit and darkPeak reject daytime boundary peaks for setting/rising targets', () {
      // Asia/Taipei (UTC+8):
      // Viewport grid: 09:00 UTC (17:00 local) .. 22:00 UTC (06:00 local), 1 h step (14 samples).
      // Sunset 09:30 UTC (17:30), civil dusk 10:00 UTC (18:00),
      // civil dawn 21:00 UTC (05:00), sunrise 21:30 UTC (05:30).
      final NightWindow night = NightWindow(
        start: DateTime.utc(2026, 4, 15, 4),
        end: DateTime.utc(2026, 4, 16, 4),
        solarMidnight: DateTime.utc(2026, 4, 15, 16),
        sunAltitudeAtMidnightDeg: -45,
        darkness: Darkness.astronomical,
        sunset: DateTime.utc(2026, 4, 15, 9, 30),
        civilDusk: DateTime.utc(2026, 4, 15, 10),
        astronomicalDusk: DateTime.utc(2026, 4, 15, 11),
        astronomicalDawn: DateTime.utc(2026, 4, 15, 20),
        civilDawn: DateTime.utc(2026, 4, 15, 21),
        sunrise: DateTime.utc(2026, 4, 15, 21, 30),
      );
      final NightGrid grid = NightGrid(
        start: DateTime.utc(2026, 4, 15, 9), // 17:00 local (daylight)
        step: const Duration(hours: 1),
        count: 14, // 17:00 .. 06:00 local
      );

      // Monotonically descending target (e.g. spring M42 setting in the evening):
      // 17:00 -> +45° (daylight), 18:00 -> +35° (civil dusk), 19:00 -> +25°, ...
      final List<Horizontal> fallingPos = <Horizontal>[
        for (int i = 0; i < 14; i++) Horizontal(240.0 + i * 3, 45.0 - i * 10),
      ];
      final List<double> fallingScores = <double>[
        0, // 17:00 daylight
        72, // 18:00 civil dusk
        65, // 19:00
        40, // 20:00
        for (int i = 4; i < 14; i++) 0,
      ];
      final PlannedTarget settingTarget = PlannedTarget(
        candidate: const CatalogCandidate(
          id: 'NGC1976',
          designation: 'M42',
          category: TargetCategory.nebula,
          dsoType: 'HII',
        ),
        raHours: 5.588,
        decDeg: -5.391,
        magnitude: 4.0,
        bestScore: 72,
        bestTime: DateTime.utc(2026, 4, 15, 10), // 18:00 local
        bestPosition: fallingPos[1],
        bestLimitingFactor: LimitingFactor.twilight,
        peakAltitudeDeg: 45,
        peakTime: DateTime.utc(2026, 4, 15, 9), // 17:00 local (daylight!)
        visibleSpans: <TimeSpan>[
          TimeSpan(
            DateTime.utc(2026, 4, 15, 10),
            DateTime.utc(2026, 4, 15, 12),
          ),
        ],
        track: TargetTrack(
          id: 'NGC1976',
          scores: fallingScores,
          positions: fallingPos,
        ),
      );

      // Must NOT report a nighttime culmination at the 17:00 daylight edge.
      expect(TonightFormat.nightTransit(settingTarget, night, grid), isNull);

      // darkPeak must be at/after civil dusk (18:00 local, +35°).
      final ({DateTime time, double altitudeDeg}) peak = TonightFormat.darkPeak(
        settingTarget,
        night,
        grid,
      );
      expect(peak.time, DateTime.utc(2026, 4, 15, 10));
      expect(peak.altitudeDeg, 35.0);

      // Observer note and card summary must cite 18:00 / 35°, never 17:00 / 45°,
      // and use the "highest after dark" wording when there is no night transit.
      final String noteEn = TonightFormat.observerNote(
        settingTarget,
        night,
        grid,
        tz,
        en,
      );
      final String noteZh = TonightFormat.observerNote(
        settingTarget,
        night,
        grid,
        tz,
        zhTw,
      );
      expect(noteEn, contains('18:00'));
      expect(noteEn, contains('highest after dark'));
      expect(noteEn, isNot(contains('peaking')));
      expect(noteEn, isNot(contains('17:00')));
      expect(noteZh, contains('18:00'));
      expect(noteZh, contains('天黑後'));
      expect(noteZh, isNot(contains('升至最高')));
      expect(noteZh, isNot(contains('17:00')));

      final String summaryEn = TonightFormat.cardSummaryLine(
        settingTarget,
        night,
        grid,
        tz,
        en,
      );
      final String summaryZh = TonightFormat.cardSummaryLine(
        settingTarget,
        night,
        grid,
        tz,
        zhTw,
      );
      expect(summaryEn, contains('18:00'));
      expect(summaryEn, contains('35°'));
      expect(summaryEn, contains('Highest after dark'));
      expect(summaryEn, isNot(contains('Peaks')));
      expect(summaryEn, isNot(contains('17:00')));
      expect(summaryZh, contains('天黑後最高 35°（18:00）'));
      expect(summaryZh, isNot(contains('達最高')));

      // Scheduled and faint non-transiting targets also use Dark wording, and
      // angular size uses targetCardSummarySizeDark.
      final PlannedTarget settingScheduled = PlannedTarget(
        candidate: const CatalogCandidate(
          id: 'NGC1976',
          designation: 'M42',
          category: TargetCategory.nebula,
          dsoType: 'HII',
          photometry: TargetPhotometry(
            magnitude: 4.0,
            majorArcmin: 85,
            minorArcmin: 60,
          ),
        ),
        raHours: settingTarget.raHours,
        decDeg: settingTarget.decDeg,
        magnitude: settingTarget.magnitude,
        bestScore: settingTarget.bestScore,
        bestTime: settingTarget.bestTime,
        bestPosition: settingTarget.bestPosition,
        bestLimitingFactor: settingTarget.bestLimitingFactor,
        peakAltitudeDeg: settingTarget.peakAltitudeDeg,
        peakTime: settingTarget.peakTime,
        visibleSpans: settingTarget.visibleSpans,
        track: settingTarget.track,
        scheduled: ScheduledObservation(
          id: 'NGC1976',
          start: DateTime.utc(2026, 4, 15, 10),
          end: DateTime.utc(2026, 4, 15, 10, 20),
          meanScore: 72,
          slew: Duration.zero,
          wait: Duration.zero,
          position: fallingPos[1],
        ),
      );
      final String schedNoteEn = TonightFormat.observerNote(
        settingScheduled,
        night,
        grid,
        tz,
        en,
      );
      final String schedNoteZh = TonightFormat.observerNote(
        settingScheduled,
        night,
        grid,
        tz,
        zhTw,
      );
      expect(schedNoteEn, contains('highest after dark'));
      expect(schedNoteEn, isNot(contains('airmass is lowest')));
      expect(schedNoteZh, contains('天黑後'));
      expect(schedNoteZh, isNot(contains('達最高仰角')));

      final String sizedSummaryEn = TonightFormat.cardSummaryLine(
        settingScheduled,
        night,
        grid,
        tz,
        en,
      );
      final String sizedSummaryZh = TonightFormat.cardSummaryLine(
        settingScheduled,
        night,
        grid,
        tz,
        zhTw,
      );
      expect(sizedSummaryEn, contains('1.4° × 1.0°'));
      expect(sizedSummaryEn, contains('Highest after dark'));
      expect(sizedSummaryEn, isNot(contains('Peaks')));
      expect(sizedSummaryZh, contains('1.4° × 1.0°'));
      expect(sizedSummaryZh, contains('天黑後最高 35°（18:00）'));

      final PlannedTarget settingFaint = PlannedTarget(
        candidate: settingTarget.candidate,
        raHours: settingTarget.raHours,
        decDeg: settingTarget.decDeg,
        magnitude: 14.0,
        bestScore: 10,
        bestTime: settingTarget.bestTime,
        bestPosition: settingTarget.bestPosition,
        bestLimitingFactor: LimitingFactor.aperture,
        peakAltitudeDeg: settingTarget.peakAltitudeDeg,
        peakTime: settingTarget.peakTime,
        visibleSpans: const <TimeSpan>[],
        track: settingTarget.track,
      );
      final String faintNoteEn = TonightFormat.observerNote(
        settingFaint,
        night,
        grid,
        tz,
        en,
      );
      final String faintNoteZh = TonightFormat.observerNote(
        settingFaint,
        night,
        grid,
        tz,
        zhTw,
      );
      expect(faintNoteEn, contains('Highest after dark'));
      expect(faintNoteEn, isNot(contains('Peaks')));
      expect(faintNoteZh, contains('天黑後最高'));
      expect(faintNoteZh, isNot(contains('達最高仰角')));

      // Monotonically ascending target toward dawn (peaks at index n-1, 06:00 daylight).
      final List<Horizontal> risingPos = <Horizontal>[
        for (int i = 0; i < 14; i++) Horizontal(90.0 + i * 3, -40.0 + i * 6),
      ];
      final PlannedTarget risingTarget = PlannedTarget(
        candidate: CatalogCandidate.fromBody(Body.venus),
        raHours: 23.0,
        decDeg: -5.0,
        magnitude: -4.0,
        bestScore: 68,
        bestTime: DateTime.utc(2026, 4, 15, 21), // 05:00 local (civil dawn)
        bestPosition: risingPos[12],
        bestLimitingFactor: LimitingFactor.twilight,
        peakAltitudeDeg: risingPos[13].altitudeDeg,
        peakTime: DateTime.utc(2026, 4, 15, 22), // 06:00 local (daylight)
        visibleSpans: <TimeSpan>[
          TimeSpan(
            DateTime.utc(2026, 4, 15, 20),
            DateTime.utc(2026, 4, 15, 21),
          ),
        ],
        track: TargetTrack(
          id: 'body:venus',
          scores: List<double>.filled(14, 0),
          positions: risingPos,
        ),
      );
      expect(TonightFormat.nightTransit(risingTarget, night, grid), isNull);
      final ({DateTime time, double altitudeDeg}) risingPeak =
          TonightFormat.darkPeak(risingTarget, night, grid);
      expect(risingPeak.time, DateTime.utc(2026, 4, 15, 21));
      expect(risingPeak.altitudeDeg, risingPos[12].altitudeDeg);

      // True interior culmination at 00:00 local (index 7, +65°).
      final List<Horizontal> transitPos = <Horizontal>[
        for (int i = 0; i < 14; i++)
          Horizontal(120.0 + i * 10, 65.0 - (i - 7).abs() * 8.0),
      ];
      final PlannedTarget transitTarget = PlannedTarget(
        candidate: const CatalogCandidate(
          id: 'NGC6205',
          designation: 'M13',
          category: TargetCategory.cluster,
          dsoType: 'GCl',
        ),
        raHours: 16.695,
        decDeg: 36.46,
        magnitude: 5.8,
        bestScore: 88,
        bestTime: DateTime.utc(2026, 4, 15, 16), // 00:00 local
        bestPosition: transitPos[7],
        bestLimitingFactor: LimitingFactor.none,
        peakAltitudeDeg: 65,
        peakTime: DateTime.utc(2026, 4, 15, 16),
        visibleSpans: <TimeSpan>[
          TimeSpan(
            DateTime.utc(2026, 4, 15, 12),
            DateTime.utc(2026, 4, 15, 20),
          ),
        ],
        track: TargetTrack(
          id: 'NGC6205',
          scores: List<double>.filled(14, 80),
          positions: transitPos,
        ),
      );
      final ({DateTime time, double altitudeDeg})? transit =
          TonightFormat.nightTransit(transitTarget, night, grid);
      expect(transit, isNotNull);
      expect(transit!.time, DateTime.utc(2026, 4, 15, 16));
      expect(transit.altitudeDeg, 65.0);

      // True night transit keeps the standard "peaking / 升至最高 / Peaks" wording.
      final String transitNoteEn = TonightFormat.observerNote(
        transitTarget,
        night,
        grid,
        tz,
        en,
      );
      final String transitNoteZh = TonightFormat.observerNote(
        transitTarget,
        night,
        grid,
        tz,
        zhTw,
      );
      final String transitSummaryEn = TonightFormat.cardSummaryLine(
        transitTarget,
        night,
        grid,
        tz,
        en,
      );
      final String transitSummaryZh = TonightFormat.cardSummaryLine(
        transitTarget,
        night,
        grid,
        tz,
        zhTw,
      );
      expect(transitNoteEn, contains('peaking at 65.0° near 00:00'));
      expect(transitNoteEn, isNot(contains('highest after dark')));
      expect(transitNoteZh, contains('升至最高 65.0°'));
      expect(transitNoteZh, isNot(contains('天黑後')));
      expect(transitSummaryEn, contains('Peaks 65° at 00:00'));
      expect(transitSummaryEn, isNot(contains('Highest after dark')));
      expect(transitSummaryZh, contains('00:00 達最高 65°'));
      expect(transitSummaryZh, isNot(contains('天黑後')));

      // Polar day: no night transit; darkPeak falls back to bestTime.
      final NightWindow polarDay = NightWindow(
        start: DateTime.utc(2026, 6, 21, 12),
        end: DateTime.utc(2026, 6, 22, 12),
        solarMidnight: DateTime.utc(2026, 6, 22),
        sunAltitudeAtMidnightDeg: 5.0,
        darkness: Darkness.polarDay,
      );
      expect(TonightFormat.nightTransit(transitTarget, polarDay, grid), isNull);
      final ({DateTime time, double altitudeDeg}) polarFallback =
          TonightFormat.darkPeak(transitTarget, polarDay, grid);
      expect(polarFallback.time, transitTarget.bestTime);
      expect(polarFallback.altitudeDeg, transitTarget.bestPosition.altitudeDeg);
    });

    test('l10n wording for aperture limit and airmass column is clear', () {
      expect(zhTw.targetLimitExplainAperture, contains('太暗'));
      expect(zhTw.targetDetailColAirmass, '大氣質量');
      expect(en.targetDetailColAirmass, 'Airmass');
    });

    test('conditionHint returns below-limit or DSO-hard warnings only', () {
      final DateTime t0 = DateTime.utc(2026, 12, 14, 14);
      final TargetTrack emptyTrack = TargetTrack(
        id: 't',
        scores: const <double>[],
        positions: const <Horizontal>[],
      );
      PlannedTarget makeTarget({
        required CatalogCandidate candidate,
        required double bestScore,
        required bool isVisible,
      }) => PlannedTarget(
        candidate: candidate,
        raHours: 5.5,
        decDeg: -5.0,
        magnitude: 8.5,
        bestScore: bestScore,
        bestTime: t0,
        bestPosition: const Horizontal(180, 45),
        bestLimitingFactor: LimitingFactor.aperture,
        peakAltitudeDeg: 45,
        peakTime: t0,
        visibleSpans: isVisible
            ? <TimeSpan>[TimeSpan(t0, t0.add(const Duration(hours: 2)))]
            : const <TimeSpan>[],
        track: emptyTrack,
      );

      const CatalogCandidate dso = CatalogCandidate(
        id: 'NGC4258',
        designation: 'M106',
        category: TargetCategory.galaxy,
        dsoType: 'G',
        messierNumber: 106,
      );
      const CatalogCandidate star = CatalogCandidate(
        id: 'HYG24436',
        designation: 'β Ori',
        category: TargetCategory.star,
      );
      final CatalogCandidate planet = CatalogCandidate.fromBody(Body.jupiter);

      // Invisible DSO -> below-limit hint.
      expect(
        TonightFormat.conditionHint(
          makeTarget(candidate: dso, bestScore: 10, isVisible: false),
          en,
        ),
        en.targetExpectBelowLimit,
      );
      expect(
        TonightFormat.conditionHint(
          makeTarget(candidate: dso, bestScore: 10, isVisible: false),
          zhTw,
        ),
        zhTw.targetExpectBelowLimit,
      );

      // Visible DSO near equipment limit (bestScore < 55) -> DSO-hard hint.
      expect(
        TonightFormat.conditionHint(
          makeTarget(candidate: dso, bestScore: 48, isVisible: true),
          en,
        ),
        en.targetExpectDsoHard,
      );

      // Comfortable visible DSO (bestScore >= 55) -> null.
      expect(
        TonightFormat.conditionHint(
          makeTarget(candidate: dso, bestScore: 55, isVisible: true),
          en,
        ),
        isNull,
      );

      // Invisible star -> below-limit hint; visible star with low score -> null.
      expect(
        TonightFormat.conditionHint(
          makeTarget(candidate: star, bestScore: 15, isVisible: false),
          en,
        ),
        en.targetExpectBelowLimit,
      );
      expect(
        TonightFormat.conditionHint(
          makeTarget(candidate: star, bestScore: 45, isVisible: true),
          en,
        ),
        isNull,
      );

      // Solar system bodies -> null even when low score or invisible.
      expect(
        TonightFormat.conditionHint(
          makeTarget(candidate: planet, bestScore: 10, isVisible: false),
          en,
        ),
        isNull,
      );
    });
  });
}
