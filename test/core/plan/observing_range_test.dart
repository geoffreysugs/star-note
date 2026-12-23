import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/time_span.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/time_zone_rules.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

ObservingSite _site(String zone, double lat, double lon) => ObservingSite(
  id: 's',
  name: 's',
  latitudeDeg: lat,
  longitudeDeg: lon,
  elevationM: 0,
  timeZoneId: zone,
);

const CatalogCandidate _polarStar = CatalogCandidate(
  id: 'POLAR',
  designation: 'α UMi',
  category: TargetCategory.star,
  raHours: 2.53,
  decDeg: 89.26,
  photometry: TargetPhotometry(magnitude: 2),
);

TonightPlan _build(
  ObservingSite site,
  LocalDate date,
  ObservingTimeRange? range,
) => TonightPlanner.build(
  site: site,
  eveningDate: date,
  instrument: const Instrument.nakedEye(),
  darkSky: SkyBrightness.fromBortle(3),
  candidates: <CatalogCandidate>[
    ...TonightPlanner.solarSystemCandidates(),
    _polarStar,
  ],
  timeRange: range,
);

int _m(int hour, [int minute = 0]) => hour * 60 + minute;

void main() {
  setUpAll(TimeZoneRules.ensureInitialized);

  test('clock text and ranges are validated within one noon-to-noon night', () {
    expect(ObservingTimeRange.parseClock('20:00'), _m(20));
    expect(ObservingTimeRange.parseClock('2330'), _m(23, 30));
    expect(ObservingTimeRange.parseClock('8：05'), _m(8, 5));
    expect(ObservingTimeRange.parseClock('1'), _m(1));
    for (final String bad in <String>['24:00', '12:60', 'x', '', '1:2:3']) {
      expect(ObservingTimeRange.parseClock(bad), isNull, reason: bad);
    }
    expect(ObservingTimeRange.isValid(_m(20), _m(23, 30)), isTrue);
    expect(ObservingTimeRange.isValid(_m(23), _m(1)), isTrue);
    expect(ObservingTimeRange.isValid(_m(12), _m(12)), isTrue);
    expect(ObservingTimeRange.isValid(_m(23), _m(22)), isFalse);
    expect(ObservingTimeRange.isValid(_m(20), _m(20, 20)), isFalse);
    // Crossing local noon belongs to two nights.
    expect(ObservingTimeRange.isValid(_m(11), _m(13)), isFalse);
  });

  test('a range crosses midnight and follows daylight-saving changes', () {
    expect(
      ObservingTimeRange(
        _m(23),
        _m(1, 30),
      ).resolve('Asia/Taipei', 2026, 12, 14),
      TimeSpan(
        DateTime.utc(2026, 12, 14, 15),
        DateTime.utc(2026, 12, 14, 17, 30),
      ),
    );
    // New York springs forward at 02:00 on 2026-03-08: one hour is missing.
    expect(
      ObservingTimeRange(
        _m(1),
        _m(4),
      ).resolve('America/New_York', 2026, 3, 7)!.duration,
      const Duration(hours: 2),
    );
    expect(
      ObservingTimeRange(_m(2), _m(3)).resolve('America/New_York', 2026, 3, 7),
      isNull,
    );
    // It falls back on 2026-11-01: 00:30 to 02:30 lasts three hours.
    expect(
      ObservingTimeRange(
        _m(0, 30),
        _m(2, 30),
      ).resolve('America/New_York', 2026, 10, 31)!.duration,
      const Duration(hours: 3),
    );
  });

  test('scores, best times and the schedule stay inside the range', () {
    final ObservingSite taipei = _site('Asia/Taipei', 25.03, 121.56);
    const LocalDate date = LocalDate(2026, 12, 14);
    final ObservingTimeRange range = ObservingTimeRange(_m(20), _m(23, 35));
    final TonightPlan plan = _build(taipei, date, range);
    final TimeSpan span = range.resolve('Asia/Taipei', 2026, 12, 14)!;

    expect(plan.rangeStatus, RangeStatus.dark);
    expect(plan.timeRange, range);
    expect(plan.grid.start, span.start);
    expect(span.end.difference(plan.grid.end).abs().inSeconds, 0);
    expect(plan.viewport, TimeSpan(plan.grid.start, plan.grid.end));
    expect(plan.targets, isNotEmpty);
    for (final PlannedTarget t in plan.targets) {
      expect(span.contains(t.bestTime), isTrue, reason: t.candidate.id);
      for (final TimeSpan v in t.visibleSpans) {
        expect(span.contains(v.start) && span.contains(v.end), isTrue);
      }
    }
    expect(plan.schedule.entries, isNotEmpty);
    for (final e in plan.schedule.entries) {
      expect(e.start.isBefore(span.start), isFalse);
      expect(e.end.isAfter(span.end.add(const Duration(seconds: 1))), isFalse);
    }
    // Logging still counts the whole night.
    expect(plan.acrossWholeNight.viewport.duration > span.duration, isTrue);
    expect(plan.without(<String>{'POLAR'}).timeRange, range);
    expect(_build(taipei, date, null).rangeStatus, RangeStatus.none);
  });

  test(
    'the Moon counts for the chosen hours, its text for the whole night',
    () {
      final ObservingSite taipei = _site('Asia/Taipei', 25.03, 121.56);
      // Full Moon on 2026-12-24: up from dusk to dawn.
      const LocalDate full = LocalDate(2026, 12, 24);
      final TonightPlan dusk = _build(
        taipei,
        full,
        ObservingTimeRange(_m(17, 40), _m(18, 10)),
      );
      expect(dusk.rangeStatus, RangeStatus.twilight);
      expect(dusk.moon.isUpDuringDark, isTrue);
      expect(dusk.suitabilityScore, lessThanOrEqualTo(74));
      expect(
        dusk.suitabilityScore,
        _build(taipei, full, null).suitabilityScore,
      );
      // Four days later it rises late in the evening.
      const LocalDate waning = LocalDate(2026, 12, 28);
      final TonightPlan early = _build(
        taipei,
        waning,
        ObservingTimeRange(_m(19), _m(20)),
      );
      expect(early.moon.isUpDuringDark, isTrue);
      expect(
        early.suitabilityScore,
        greaterThan(_build(taipei, waning, null).suitabilityScore),
      );
    },
  );

  test('a daylight range lists nothing and says why', () {
    final TonightPlan plan = _build(
      _site('Asia/Taipei', 25.03, 121.56),
      const LocalDate(2026, 12, 14),
      ObservingTimeRange(_m(13), _m(15)),
    );
    expect(plan.rangeStatus, RangeStatus.daylight);
    expect(plan.targets, isEmpty);
    expect(plan.schedule.entries, isEmpty);
  });

  test('a range that the clock change removes falls back to the night', () {
    final TonightPlan plan = _build(
      _site('America/New_York', 40.7, -74),
      const LocalDate(2026, 3, 7),
      ObservingTimeRange(_m(2), _m(3)),
    );
    expect(plan.rangeStatus, RangeStatus.skipped);
    expect(plan.nightViewport, isNull);
    expect(plan.targets, isNotEmpty);
  });

  test('polar night is usable at noon, polar day is not', () {
    final ObservingSite svalbard = _site('Europe/Berlin', 78.2, 15.6);
    final TonightPlan winter = _build(
      svalbard,
      const LocalDate(2026, 12, 21),
      ObservingTimeRange(_m(1), _m(3)),
    );
    expect(winter.rangeStatus, RangeStatus.dark);
    expect(winter.targets, isNotEmpty);
    final TonightPlan summer = _build(
      svalbard,
      const LocalDate(2026, 6, 21),
      ObservingTimeRange(_m(23), _m(1)),
    );
    expect(summer.rangeStatus, RangeStatus.daylight);
    expect(summer.targets, isEmpty);
    // Evening civil twilight in Taipei.
    final TonightPlan dusk = _build(
      _site('Asia/Taipei', 25.03, 121.56),
      const LocalDate(2026, 12, 14),
      ObservingTimeRange(_m(17, 20), _m(18)),
    );
    expect(dusk.rangeStatus, RangeStatus.twilight);
  });
}
