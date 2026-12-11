import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/features/debug/ephemeris_page.dart';
import 'package:star_note/features/debug/ephemeris_query.dart';
import 'package:star_note/features/debug/ephemeris_report.dart';
import 'package:star_note/features/settings/locale_controller.dart';

({EphemerisQuery? query, QueryField? error}) _parse({
  String date = '2026-12-11',
  String time = '21:00',
  String offset = '+8',
  String lat = '25.033',
  String lon = '121.565',
  String elev = '10',
}) => EphemerisQuery.parse(
  date: date,
  time: time,
  utcOffset: offset,
  latitude: lat,
  longitude: lon,
  elevation: elev,
);

void main() {
  group('EphemerisQuery', () {
    test('local time and offset become UTC', () {
      final EphemerisQuery q = _parse().query!;
      expect(q.utc, DateTime.utc(2026, 12, 11, 13));
      expect(q.utcOffset, const Duration(hours: 8));
      expect(q.observer.latitudeDeg, 25.033);
      expect(q.observer.elevationM, 10);
    });

    test('offset accepts hours, decimals, hh:mm and typographic minus', () {
      expect(EphemerisQuery.parseUtcOffset('8'), const Duration(hours: 8));
      expect(
        EphemerisQuery.parseUtcOffset('+05:30'),
        const Duration(hours: 5, minutes: 30),
      );
      expect(
        EphemerisQuery.parseUtcOffset('-3.5'),
        const Duration(hours: -3, minutes: -30),
      );
      expect(
        EphemerisQuery.parseUtcOffset('−3:30'),
        const Duration(hours: -3, minutes: -30),
      );
      expect(EphemerisQuery.parseUtcOffset('+15'), isNull);
      expect(EphemerisQuery.parseUtcOffset('abc'), isNull);
    });

    test('reports the first invalid field', () {
      expect(_parse(date: '2026-02-30').error, QueryField.date);
      expect(_parse(date: '11/12/2026').error, QueryField.date);
      expect(_parse(time: '24:00').error, QueryField.time);
      expect(_parse(offset: '').error, QueryField.utcOffset);
      expect(_parse(lat: '91').error, QueryField.latitude);
      expect(_parse(lon: '-181').error, QueryField.longitude);
      expect(_parse(elev: 'high').error, QueryField.elevation);
    });

    test('empty elevation means sea level', () {
      expect(_parse(elev: ' ').query!.observer.elevationM, 0);
    });
  });

  group('localNoonUtc', () {
    const Duration taipei = Duration(hours: 8);

    test('an evening belongs to the same date', () {
      expect(
        localNoonUtc(DateTime.utc(2026, 12, 11, 13), taipei),
        DateTime.utc(2026, 12, 11, 4),
      );
    });

    test('after midnight belongs to the previous evening', () {
      // 01:00 on the 12th in Taipei.
      expect(
        localNoonUtc(DateTime.utc(2026, 12, 11, 17), taipei),
        DateTime.utc(2026, 12, 11, 4),
      );
    });

    test('negative offsets', () {
      // 20:00 on the 10th in UTC−5 is 01:00 UTC on the 11th.
      expect(
        localNoonUtc(DateTime.utc(2026, 12, 11, 1), const Duration(hours: -5)),
        DateTime.utc(2026, 12, 10, 17),
      );
    });
  });

  group('EphemerisReport', () {
    test('lists Sun, Moon and planets with a consistent night', () {
      final EphemerisQuery q = _parse().query!;
      final EphemerisReport r = EphemerisReport.compute(
        q.observer,
        q.utc,
        q.utcOffset,
      );
      expect(r.rows.map((EphemerisRow e) => e.body), EphemerisReport.bodies);
      final EphemerisRow sun = r.rows.first;
      // 21:00 in Taipei in December: the Sun is well down.
      expect(sun.position.horizontal.altitudeDeg, lessThan(-30));
      expect(sun.magnitude, closeTo(-26.7, 0.2));
      expect(r.night.darkness, Darkness.astronomical);
      expect(r.night.sunset!.isBefore(q.utc), isTrue);
      expect(r.night.sunrise!.isAfter(q.utc), isTrue);
      for (final EphemerisRow e in r.rows) {
        expect(e.nextTransit.time.isAfter(q.utc), isTrue);
      }
    });

    test('Tromsø in December: the Sun never rises', () {
      final EphemerisQuery q = _parse(
        offset: '+1',
        lat: '69.649',
        lon: '18.956',
        time: '12:00',
        date: '2026-12-21',
      ).query!;
      final EphemerisReport r = EphemerisReport.compute(
        q.observer,
        q.utc,
        q.utcOffset,
      );
      expect(r.rows.first.nextRise, isNull);
      expect(r.night.isPolarNight, isTrue);
    });
  });

  group('EphemerisPage', () {
    Future<void> pumpPage(WidgetTester tester, Locale locale) async {
      final LocaleController controller = LocaleController(locale);
      addTearDown(controller.dispose);
      tester.view.physicalSize = const Size(1440, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        StarNoteApp(
          localeController: controller,
          home: EphemerisPage(
            initialTime: DateTime.utc(2026, 12, 11, 13),
            initialUtcOffset: const Duration(hours: 8),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the stamp, every body and the night table', (
      WidgetTester tester,
    ) async {
      await pumpPage(tester, const Locale('en'));
      expect(
        find.text('2026-12-11 21:00 UTC+08:00   +25.033° +121.565° 10 m'),
        findsOneWidget,
      );
      for (final String name in <String>[
        'Sun',
        'Moon',
        'Mercury',
        'Jupiter',
        'Neptune',
      ]) {
        expect(find.text(name), findsOneWidget);
      }
      expect(find.text('Full astronomical night'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a preset recomputes for that site', (
      WidgetTester tester,
    ) async {
      await pumpPage(tester, const Locale('zh', 'TW'));
      expect(find.text('太陽'), findsOneWidget);
      await tester.tap(find.text('特羅姆瑟'));
      await tester.pumpAndSettle();
      // Same local clock time, now read as UTC+1 at 69.6° N.
      expect(
        find.text('2026-12-11 21:00 UTC+01:00   +69.649° +18.956° 10 m'),
        findsOneWidget,
      );
    });

    testWidgets('an invalid field shows an error and keeps the old report', (
      WidgetTester tester,
    ) async {
      await pumpPage(tester, const Locale('en'));
      await tester.enterText(
        find.byKey(const ValueKey<QueryField>(QueryField.latitude)),
        '123',
      );
      await tester.tap(find.text('Compute'));
      await tester.pumpAndSettle();
      expect(find.text('Not a valid value'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('stamp')), findsOneWidget);
    });

    testWidgets('narrow phone width does not overflow', (
      WidgetTester tester,
    ) async {
      await pumpPage(tester, const Locale('zh', 'TW'));
      tester.view.physicalSize = const Size(360, 780);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('home links to the ephemeris page', (WidgetTester tester) async {
    final LocaleController controller = LocaleController(const Locale('en'));
    addTearDown(controller.dispose);
    await tester.pumpWidget(StarNoteApp(localeController: controller));
    await tester.tap(find.text('Ephemeris check'));
    await tester.pumpAndSettle();
    expect(find.byType(EphemerisPage), findsOneWidget);
  });
}
