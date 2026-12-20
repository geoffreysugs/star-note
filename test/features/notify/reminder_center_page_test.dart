import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/notify/notify.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/weather/weather_models.dart';
import 'package:star_note/features/notify/reminder_center_page.dart';
import 'package:star_note/features/notify/reminder_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

WeatherForecast _forecast(DateTime startUtc, double cloudPct) {
  return WeatherForecast(
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    fetchedAtUtc: startUtc,
    hourly: <HourlyWeather>[
      for (int i = 0; i < 8; i++)
        HourlyWeather(
          timeUtc: startUtc.add(Duration(hours: i)),
          cloudCoverPct: cloudPct,
          cloudLowPct: cloudPct,
          cloudMidPct: 0,
          cloudHighPct: 0,
          relativeHumidityPct: 55,
          dewPointC: 12,
          windSpeedKmh: 10,
          temperatureC: 18,
        ),
    ],
  );
}

ReminderEvaluationInput _sampleInput(DateTime now) {
  final DateTime nightStart = now.add(const Duration(hours: 6));
  final DateTime nightEnd = nightStart.add(const Duration(hours: 8));
  return ReminderEvaluationInput(
    nowUtc: now,
    siteId: 'taipei',
    siteName: 'Taipei',
    nightStartUtc: nightStart,
    nightEndUtc: nightEnd,
    moonIlluminationPct: 4,
    previousForecast: _forecast(nightStart, 82),
    forecast: _forecast(nightStart, 18),
    events: <UpcomingEventInput>[
      UpcomingEventInput(
        id: 'eclipse-2026',
        kind: ReminderEventKind.solarEclipse,
        startsAtUtc: now.add(const Duration(days: 2)),
        endsAtUtc: now.add(const Duration(days: 2, hours: 2)),
        eclipseKind: 'partial',
      ),
    ],
  );
}

void main() {
  final DateTime now = DateTime.utc(2026, 12, 20, 12);

  testWidgets('displays empty state and session-only banner', (
    WidgetTester tester,
  ) async {
    final ReminderController ctrl = ReminderController(sessionOnly: true);
    await tester.pumpWidget(
      StarNoteApp(
        localeController: LocaleController(const Locale('en')),
        reminderController: ctrl,
        home: ReminderCenterPage(controller: ctrl, now: now),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('No reminders match right now'), findsOneWidget);
    expect(find.textContaining('Local storage is unavailable'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dismisses, restores, and toggles rules', (
    WidgetTester tester,
  ) async {
    final ReminderController ctrl = ReminderController(clock: () => now)
      ..evaluate(_sampleInput(now));

    await tester.pumpWidget(
      StarNoteApp(
        localeController: LocaleController(const Locale('en')),
        reminderController: ctrl,
        home: ReminderCenterPage(controller: ctrl, now: now),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Forecast clearing'), findsOneWidget);
    expect(find.text('Clear new-moon night'), findsOneWidget);
    expect(find.text('Solar eclipse (Partial)'), findsOneWidget);

    // Dismiss the active weather-improving reminder.
    await tester.tap(find.text('Dismiss').first);
    await tester.pumpAndSettle();
    expect(ctrl.dismissedIds, contains('weather-improving:taipei:2026-12-20'));
    expect(find.text('Dismissed'), findsOneWidget);

    // Restore it.
    await tester.tap(find.text('Restore').first);
    await tester.pumpAndSettle();
    expect(ctrl.dismissedIds, isEmpty);

    // Toggle clear-new-moon rule off.
    final Finder ruleSwitch = find.descendant(
      of: find.byKey(const ValueKey<String>('reminder-rule-clear-new-moon')),
      matching: find.byType(Switch),
    );
    await tester.ensureVisible(ruleSwitch);
    await tester.pumpAndSettle();
    await tester.tap(ruleSwitch);
    await tester.pumpAndSettle();
    expect(ctrl.settings.clearNewMoonEnabled, isFalse);
    expect(find.text('Clear new-moon night'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders without overflow at 360dp 145% scale and 1440px', (
    WidgetTester tester,
  ) async {
    for (final Size size in const <Size>[Size(360, 800), Size(1440, 900)]) {
      for (final Locale locale in const <Locale>[
        Locale('zh', 'TW'),
        Locale('en'),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ReminderController ctrl = ReminderController(clock: () => now)
          ..evaluate(_sampleInput(now));
        final DisplayController display = DisplayController(
          null,
          const DisplaySettings(textSize: TextSizeMode.extraLarge),
        );

        await tester.pumpWidget(
          StarNoteApp(
            localeController: LocaleController(locale),
            displayController: display,
            reminderController: ctrl,
            home: ReminderCenterPage(controller: ctrl, now: now),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow at $size / $locale',
        );
      }
    }
  });

  testWidgets('red-light mode emits zero green and blue pixels', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final GlobalKey boundaryKey = GlobalKey();
    final ReminderController ctrl = ReminderController(clock: () => now)
      ..evaluate(_sampleInput(now));
    final DisplayController display = DisplayController(
      null,
      const DisplaySettings(appearance: Appearance.red),
    );

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: StarNoteApp(
          localeController: LocaleController(const Locale('zh', 'TW')),
          displayController: display,
          reminderController: ctrl,
          home: ReminderCenterPage(controller: ctrl, now: now),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final RenderRepaintBoundary boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final ByteData? bytes = await tester.runAsync<ByteData?>(() async {
      final ui.Image image = await boundary.toImage();
      return image.toByteData();
    });
    expect(bytes, isNotNull);

    int nonRedPixels = 0;
    final Uint8List data = bytes!.buffer.asUint8List();
    for (int i = 0; i < data.length; i += 4) {
      if (data[i + 1] != 0 || data[i + 2] != 0) {
        nonRedPixels++;
      }
    }
    expect(nonRedPixels, 0);
  });
}
