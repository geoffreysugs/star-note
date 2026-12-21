import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/notify/notify.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/store/preference_store.dart';
import 'package:star_note/features/notify/reminder_center_page.dart';
import 'package:star_note/features/notify/reminder_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';
import 'package:star_note/ui/theme/palette.dart';

Widget _app({
  required ReminderController ctrl,
  required Widget home,
  Locale locale = const Locale('zh', 'TW'),
  DisplaySettings display = const DisplaySettings(),
}) => StarNoteApp(
  localeController: LocaleController(locale),
  displayController: DisplayController(null, display),
  reminderController: ctrl,
  home: home,
);

void main() {
  final DateTime now = DateTime.utc(2026, 12, 21, 12);

  testWidgets('shows unsupported notice when backend is not wired', (
    WidgetTester tester,
  ) async {
    final ReminderController ctrl = ReminderController(
      preferences: MemoryPreferenceStore(),
      notificationDispatcher: const UnsupportedNotificationDispatcher(),
    );
    await ctrl.load();

    await tester.pumpWidget(
      _app(
        ctrl: ctrl,
        home: ReminderCenterPage(controller: ctrl, now: now),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('reminder-system-unsupported')),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const ValueKey<String>('reminder-system-notifications-switch'),
      ),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('reminder-send-test')),
      findsNothing,
    );
  });

  testWidgets(
    'requests permission when denied and sends test notification once granted',
    (WidgetTester tester) async {
      final MemoryNotificationDispatcher dispatcher =
          MemoryNotificationDispatcher(
            permission: NotificationPermissionStatus.denied,
            requestResult: NotificationPermissionStatus.granted,
          );
      final ReminderController ctrl = ReminderController(
        preferences: MemoryPreferenceStore(),
        notificationDispatcher: dispatcher,
      );
      await ctrl.load();

      await tester.pumpWidget(
        _app(
          ctrl: ctrl,
          locale: const Locale('en'),
          home: ReminderCenterPage(controller: ctrl, now: now),
        ),
      );
      await tester.pumpAndSettle();

      final Finder requestBtn = find.byKey(
        const ValueKey<String>('reminder-request-permission'),
      );
      await tester.scrollUntilVisible(
        requestBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(requestBtn, findsOneWidget);
      await tester.tap(requestBtn);
      await tester.pumpAndSettle();

      expect(dispatcher.requestCalls, 1);
      expect(requestBtn, findsNothing);

      final Finder testBtn = find.byKey(
        const ValueKey<String>('reminder-send-test'),
      );
      await tester.scrollUntilVisible(
        testBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(testBtn);
      await tester.pumpAndSettle();

      expect(dispatcher.shown, hasLength(1));
      expect(dispatcher.shown.single.id, ReminderController.testNotificationId);
      expect(find.text('Test notification sent.'), findsOneWidget);
    },
  );

  testWidgets('shows signal banner when permission is permanently denied', (
    WidgetTester tester,
  ) async {
    final MemoryNotificationDispatcher dispatcher =
        MemoryNotificationDispatcher(
          permission: NotificationPermissionStatus.permanentlyDenied,
        );
    final ReminderController ctrl = ReminderController(
      preferences: MemoryPreferenceStore(),
      notificationDispatcher: dispatcher,
    );
    await ctrl.load();

    await tester.pumpWidget(
      _app(
        ctrl: ctrl,
        home: ReminderCenterPage(controller: ctrl, now: now),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('reminder-permission-blocked')),
      findsOneWidget,
    );
  });

  testWidgets('buildPayload appends solar safety warning for solar eclipse', (
    WidgetTester tester,
  ) async {
    late AppLocalizations capturedL10n;
    final ReminderController ctrl = ReminderController(
      preferences: MemoryPreferenceStore(),
    );
    await tester.pumpWidget(
      _app(
        ctrl: ctrl,
        locale: const Locale('en'),
        home: Builder(
          builder: (BuildContext context) {
            capturedL10n = AppLocalizations.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final ReminderItem solarItem = ReminderItem(
      id: 'event:solar-eclipse:2026-08-12',
      kind: ReminderRuleKind.eventStarting,
      scheduledAtUtc: now,
      windowStartUtc: now.add(const Duration(hours: 2)),
      event: UpcomingEventInput(
        id: 'solar-eclipse:2026-08-12',
        kind: ReminderEventKind.solarEclipse,
        startsAtUtc: now.add(const Duration(hours: 2)),
        eclipseKind: 'total',
      ),
    );
    final NotificationPayload payload = ReminderCenterPage.buildPayload(
      capturedL10n,
      solarItem,
      null,
    );
    expect(payload.isSolarSafety, isTrue);
    expect(payload.body, contains(capturedL10n.remindersSolarSafetyLine));
  });

  testWidgets('renders cleanly at 360dp with 145% text scale (zh-TW & en)', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    for (final Locale locale in const <Locale>[
      Locale('zh', 'TW'),
      Locale('en'),
    ]) {
      final ReminderController ctrl = ReminderController(
        preferences: MemoryPreferenceStore(),
        notificationDispatcher: MemoryNotificationDispatcher(
          permission: NotificationPermissionStatus.denied,
        ),
      );
      await ctrl.load();

      await tester.pumpWidget(
        _app(
          ctrl: ctrl,
          locale: locale,
          display: const DisplaySettings(textSize: TextSizeMode.extraLarge),
          home: ReminderCenterPage(controller: ctrl, now: now),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final Finder testBtn = find.byKey(
        const ValueKey<String>('reminder-send-test'),
      );
      await tester.scrollUntilVisible(
        testBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('red-light mode contains only pure red pixels', (
    WidgetTester tester,
  ) async {
    final GlobalKey boundaryKey = GlobalKey();
    final ReminderController ctrl = ReminderController(
      preferences: MemoryPreferenceStore(),
      notificationDispatcher: MemoryNotificationDispatcher(
        permission: NotificationPermissionStatus.permanentlyDenied,
      ),
    );
    await ctrl.load();

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: _app(
          ctrl: ctrl,
          display: const DisplaySettings(appearance: Appearance.red),
          home: ReminderCenterPage(controller: ctrl, now: now),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final RenderRepaintBoundary boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final ByteData? data = await tester.runAsync<ByteData?>(() async {
      final ui.Image image = await boundary.toImage();
      try {
        return await image.toByteData();
      } finally {
        image.dispose();
      }
    });
    expect(data, isNotNull);

    int impure = 0;
    for (int i = 0; i < data!.lengthInBytes; i += 4) {
      final int g = data.getUint8(i + 1);
      final int b = data.getUint8(i + 2);
      if (g != 0 || b != 0) {
        impure++;
      }
    }
    expect(impure, 0);
  });
}
