import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/time_zone_rules.dart';
import 'package:star_note/core/plan/best_nights.dart';
import 'package:star_note/core/plan/tonight_plan.dart' show LocalDate;
import 'package:star_note/core/weather/weather.dart';
import 'package:star_note/features/tonight/best_nights_page.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';
import 'package:star_note/ui/theme/app_theme.dart';
import 'package:star_note/ui/theme/palette.dart';

void main() {
  setUpAll(TimeZoneRules.ensureInitialized);

  late final ObservingSite taipei;

  setUpAll(() {
    taipei = ObservingSite(
      id: 'taipei',
      name: 'Taipei Observatory',
      latitudeDeg: 25.033,
      longitudeDeg: 121.565,
      elevationM: 20,
      timeZoneId: 'Asia/Taipei',
    );
  });

  const LocalDate start = LocalDate(2026, 12, 9);

  WeatherForecast buildForecast({required int hours}) {
    final DateTime base = DateTime.utc(2026, 12, 9);
    return WeatherForecast(
      latitudeDeg: taipei.latitudeDeg,
      longitudeDeg: taipei.longitudeDeg,
      fetchedAtUtc: base,
      hourly: <HourlyWeather>[
        for (int i = 0; i < hours; i++)
          HourlyWeather(
            timeUtc: base.add(Duration(hours: i)),
            cloudCoverPct: i < 48 ? 10 : 80,
            cloudLowPct: i < 48 ? 10 : 80,
            cloudMidPct: 0,
            cloudHighPct: 0,
            relativeHumidityPct: 60,
            dewPointC: 11,
            temperatureC: 17,
            windSpeedKmh: 9,
            windSpeed250hPaKmh: 40,
          ),
      ],
    );
  }

  Widget wrap({
    required Widget child,
    Locale locale = const Locale('zh', 'TW'),
    Appearance appearance = Appearance.night,
    double textScale = 1.0,
  }) => MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.build(appearance),
    builder: (BuildContext context, Widget? home) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: home ?? const SizedBox.shrink(),
    ),
    home: child,
  );

  testWidgets('switches between 14 and 7 nights and selects calendar cells', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        child: BestNightsPage(
          site: taipei,
          startDate: start,
          initialWeatherResult: WeatherFetchResult(
            source: WeatherDataSource.live,
            forecast: buildForecast(hours: 14 * 24),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('best-nights-cell-2026-12-22')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('best-nights-range-7')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('best-nights-cell-2026-12-22')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('best-nights-cell-2026-12-15')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('best-nights-cell-2026-12-12')),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('best-nights-detail')),
        matching: find.text('2026-12-12'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('pops chosen LocalDate when tapping Open this night', (
    WidgetTester tester,
  ) async {
    LocalDate? popped;
    await tester.pumpWidget(
      wrap(
        locale: const Locale('en'),
        child: Builder(
          builder: (BuildContext context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                popped = await Navigator.of(context).push<LocalDate>(
                  MaterialPageRoute<LocalDate>(
                    builder: (BuildContext _) =>
                        BestNightsPage(site: taipei, startDate: start),
                  ),
                );
              },
              child: const Text('launch'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('launch'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey<String>('best-nights-cell-2026-12-11')),
    );
    await tester.pumpAndSettle();

    final Finder openBtn = find.byKey(
      const ValueKey<String>('best-nights-open-tonight'),
    );
    await tester.ensureVisible(openBtn);
    await tester.pumpAndSettle();
    await tester.tap(openBtn);
    await tester.pumpAndSettle();

    expect(popped, const LocalDate(2026, 12, 11));
  });

  testWidgets('shows moon-only notice when no weather forecast is available', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        locale: const Locale('en'),
        child: BestNightsPage(site: taipei, startDate: start),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'No weather forecast loaded. Showing lunar darkness scores only.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('exposes descriptive semantics for scored and polar-day cells', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        wrap(
          locale: const Locale('en'),
          child: BestNightsPage(
            site: taipei,
            startDate: start,
            initialWeatherResult: WeatherFetchResult(
              source: WeatherDataSource.live,
              forecast: buildForecast(hours: 15 * 24),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final BestNightEntry expected = BestNightsCalendar.compute(
        site: taipei,
        startDate: start,
        forecast: buildForecast(hours: 15 * 24),
      ).first;
      final String expectedRating = switch (expected.rating) {
        BestNightRating.excellent => 'Excellent',
        BestNightRating.good => 'Good',
        BestNightRating.fair => 'Fair',
        BestNightRating.poor => 'Poor',
        BestNightRating.polarDay => 'Midnight sun',
      };

      final SemanticsNode cellNode = tester.getSemantics(
        find.byKey(const ValueKey<String>('best-nights-cell-2026-12-09')),
      );
      expect(
        cellNode.label,
        '2026-12-09, score ${expected.totalScore}, $expectedRating',
      );
      expect(
        cellNode.getSemanticsData().hasAction(ui.SemanticsAction.tap),
        isTrue,
      );

      // Selected detail ledger shows the lead-dependent weather weight.
      expect(find.text('Weather weight'), findsOneWidget);
      expect(find.text('65%'), findsOneWidget);

      // Polar day cell announces only the polar day rating (never "0").
      final ObservingSite tromso = ObservingSite(
        id: 'tromso',
        name: 'Tromso',
        latitudeDeg: 69.649,
        longitudeDeg: 18.955,
        elevationM: 10,
        timeZoneId: 'Europe/Berlin',
      );
      await tester.pumpWidget(
        wrap(
          locale: const Locale('en'),
          child: BestNightsPage(
            key: const ValueKey<String>('polar-page'),
            site: tromso,
            startDate: const LocalDate(2026, 6, 20),
            initialNights: 7,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final SemanticsNode polarNode = tester.getSemantics(
        find.byKey(const ValueKey<String>('best-nights-cell-2026-06-20')),
      );
      expect(polarNode.label, 'Midnight sun');
    } finally {
      handle.dispose();
    }
  });

  for (final Locale locale in <Locale>[
    const Locale('zh', 'TW'),
    const Locale('en'),
  ]) {
    testWidgets(
      'no overflow at 360dp 145% text scale (${locale.languageCode})',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          wrap(
            locale: locale,
            textScale: 1.45,
            child: BestNightsPage(
              site: taipei,
              startDate: start,
              initialWeatherResult: WeatherFetchResult(
                source: WeatherDataSource.live,
                forecast: buildForecast(hours: 14 * 24),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('red-light mode renders zero green and blue pixels', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final GlobalKey boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: wrap(
          appearance: Appearance.red,
          child: BestNightsPage(
            site: taipei,
            startDate: start,
            initialWeatherResult: WeatherFetchResult(
              source: WeatherDataSource.live,
              forecast: buildForecast(hours: 14 * 24),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final RenderRepaintBoundary boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final ui.Image image = (await tester.runAsync(boundary.toImage))!;
    final bytes = (await tester.runAsync(image.toByteData))!;
    for (int i = 0; i < bytes.lengthInBytes; i += 4) {
      final int g = bytes.getUint8(i + 1);
      final int b = bytes.getUint8(i + 2);
      final int a = bytes.getUint8(i + 3);
      if (a > 0) {
        expect(g, 0, reason: 'non-zero green pixel at byte $i');
        expect(b, 0, reason: 'non-zero blue pixel at byte $i');
      }
    }
    image.dispose();
  });
}
