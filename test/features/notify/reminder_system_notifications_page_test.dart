import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/notify/notify.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/solar/solar_events.dart';
import 'package:star_note/core/store/preference_store.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/notify/reminder_center_page.dart';
import 'package:star_note/features/notify/reminder_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tonight/tonight_page.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';
import 'package:star_note/ui/theme/palette.dart';

class _EmptyTonightDataSource implements TonightDataSource {
  @override
  Future<List<CatalogCandidate>> loadCandidates() async =>
      const <CatalogCandidate>[];

  @override
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  ) async => (brightness: SkyBrightness.fromBortle(4), covered: true);

  @override
  Future<void> dispose() async {}
}

class _SlowNotificationDispatcher implements SystemNotificationDispatcher {
  _SlowNotificationDispatcher(this._gate);

  final Completer<void> _gate;
  final List<NotificationPayload> shown = <NotificationPayload>[];

  @override
  bool get isSupported => true;

  @override
  Future<NotificationPermissionStatus> checkPermission() async =>
      NotificationPermissionStatus.granted;

  @override
  Future<NotificationPermissionStatus> requestPermission() async =>
      NotificationPermissionStatus.granted;

  @override
  Future<bool> show(NotificationPayload payload) async {
    await _gate.future;
    shown.add(payload);
    return true;
  }

  @override
  Future<void> cancel(String id) async {}

  @override
  Future<void> cancelAll() async {}
}

SolarSpecialEvents _dueEclipseEvents(DateTime nowUtc) {
  final DateTime startsAt = nowUtc.add(const Duration(hours: 1));
  return SolarSpecialEvents(
    fromUtc: nowUtc,
    localEclipses: <LocalSolarEclipse>[
      LocalSolarEclipse(
        kind: SolarEclipseKind.total,
        obscuration: 1.0,
        partialBegin: SolarEclipseInstant(time: startsAt, sunAltitudeDeg: 35),
        peak: SolarEclipseInstant(
          time: startsAt.add(const Duration(minutes: 45)),
          sunAltitudeDeg: 40,
        ),
        partialEnd: SolarEclipseInstant(
          time: startsAt.add(const Duration(minutes: 90)),
          sunAltitudeDeg: 30,
        ),
      ),
    ],
    globalEclipses: const <GlobalSolarEclipse>[],
    transits: const <PlanetaryTransit>[],
  );
}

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

  testWidgets(
    'buildPayload routes solar safety and regular reminders to dedicated channels',
    (WidgetTester tester) async {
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
      final NotificationPayload solarPayload = ReminderCenterPage.buildPayload(
        capturedL10n,
        solarItem,
        null,
      );
      expect(solarPayload.isSolarSafety, isTrue);
      expect(solarPayload.channelId, NotificationPayload.solarSafetyChannelId);
      expect(
        solarPayload.body,
        contains(capturedL10n.remindersSolarSafetyLine),
      );

      final ReminderItem regularItem = ReminderItem(
        id: 'clear-new-moon:2026-12-21',
        kind: ReminderRuleKind.clearNewMoon,
        scheduledAtUtc: now,
        windowStartUtc: now.add(const Duration(hours: 3)),
        cloudPct: 10,
        moonIllumPct: 4,
      );
      final NotificationPayload regularPayload =
          ReminderCenterPage.buildPayload(capturedL10n, regularItem, null);
      expect(regularPayload.isSolarSafety, isFalse);
      expect(regularPayload.channelId, NotificationPayload.defaultChannelId);
      expect(
        regularPayload.body,
        isNot(contains(capturedL10n.remindersSolarSafetyLine)),
      );
    },
  );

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

  test('dispatchDueNotifications coalesces concurrent calls so each reminder fires once', () async {
    final Completer<void> gate = Completer<void>();
    final _SlowNotificationDispatcher dispatcher = _SlowNotificationDispatcher(
      gate,
    );
    final ReminderController ctrl = ReminderController(
      preferences: MemoryPreferenceStore(),
      notificationDispatcher: dispatcher,
      initialSettings: const ReminderRuleSettings(
        systemNotificationsEnabled: true,
      ),
    );
    ctrl.evaluate(
      ReminderEvaluationInput(
        nowUtc: now,
        siteId: 'taipei',
        siteName: 'Taipei',
        events: <UpcomingEventInput>[
          UpcomingEventInput(
            id: 'solar-eclipse:2026-12-21',
            kind: ReminderEventKind.solarEclipse,
            startsAtUtc: now.add(const Duration(hours: 1)),
            eclipseKind: 'total',
          ),
        ],
      ),
    );

    NotificationPayload build(ReminderItem item) => NotificationPayload(
      id: item.id,
      title: 'Solar eclipse',
      body: 'Use a certified solar filter.',
      isSolarSafety: true,
    );

    final Future<NotificationDispatchResult> first = ctrl
        .dispatchDueNotifications(payloadBuilder: build, nowUtc: now);
    final Future<NotificationDispatchResult> second = ctrl
        .dispatchDueNotifications(payloadBuilder: build, nowUtc: now);
    expect(identical(first, second), isTrue);

    gate.complete();
    final List<NotificationDispatchResult> results = await Future.wait(
      <Future<NotificationDispatchResult>>[first, second],
    );
    expect(dispatcher.shown, hasLength(1));
    expect(results[0].deliveredCount, 1);
    expect(results[1].deliveredCount, 1);
    expect(ctrl.deliveredIds, hasLength(1));
  });

  testWidgets(
    'TonightPage dispatches due solar eclipse notification once with safety warning',
    (WidgetTester tester) async {
      final ObservingSite taipei = ObservingSite(
        id: 'taipei',
        name: 'Taipei',
        latitudeDeg: 25.033,
        longitudeDeg: 121.565,
        elevationM: 20,
        timeZoneId: 'Asia/Taipei',
      );
      final SiteController sites = SiteController(
        MemorySiteStore(
          SiteBook(sites: <ObservingSite>[taipei], selectedId: taipei.id),
        ),
      );
      await sites.load();
      final EquipmentController equipment = EquipmentController(
        MemoryEquipmentStore(EquipmentBook()),
      );
      await equipment.load();
      final MemoryNotificationDispatcher dispatcher =
          MemoryNotificationDispatcher();
      final ReminderController reminders = ReminderController(
        preferences: MemoryPreferenceStore(),
        notificationDispatcher: dispatcher,
        initialSettings: const ReminderRuleSettings(
          systemNotificationsEnabled: true,
        ),
      );
      await reminders.load();
      await reminders.setSystemNotificationsEnabled(true);

      final TonightController tonight = TonightController(
        dataSource: _EmptyTonightDataSource(),
        clock: () => now,
      );
      addTearDown(tonight.dispose);

      late AppLocalizations capturedL10n;
      Widget buildTree() => StarNoteApp(
        localeController: LocaleController(const Locale('en')),
        displayController: DisplayController(
          null,
          const DisplaySettings(weatherForecastEnabled: false),
        ),
        siteController: sites,
        equipmentController: equipment,
        reminderController: reminders,
        home: Builder(
          builder: (BuildContext context) {
            capturedL10n = AppLocalizations.of(context);
            return TonightPage(
              controller: tonight,
              now: now,
              liveNow: false,
              solarEventsProvider: (ObservingSite _, DateTime nowUtc) =>
                  _dueEclipseEvents(nowUtc),
            );
          },
        ),
      );

      await tester.pumpWidget(buildTree());
      await tester.pumpAndSettle();

      expect(dispatcher.shown, hasLength(1));
      expect(dispatcher.shown.single.isSolarSafety, isTrue);
      expect(
        dispatcher.shown.single.channelId,
        NotificationPayload.solarSafetyChannelId,
      );
      expect(
        dispatcher.shown.single.body,
        contains(capturedL10n.remindersSolarSafetyLine),
      );

      // Rebuild / re-sync must deduplicate the already-delivered reminder.
      await tester.pumpWidget(buildTree());
      await tester.pumpAndSettle();
      expect(dispatcher.shown, hasLength(1));
    },
  );

  testWidgets(
    'TonightPage does not dispatch notifications when system toggle is off',
    (WidgetTester tester) async {
      final ObservingSite taipei = ObservingSite(
        id: 'taipei',
        name: 'Taipei',
        latitudeDeg: 25.033,
        longitudeDeg: 121.565,
        elevationM: 20,
        timeZoneId: 'Asia/Taipei',
      );
      final SiteController sites = SiteController(
        MemorySiteStore(
          SiteBook(sites: <ObservingSite>[taipei], selectedId: taipei.id),
        ),
      );
      await sites.load();
      final EquipmentController equipment = EquipmentController(
        MemoryEquipmentStore(EquipmentBook()),
      );
      await equipment.load();
      final MemoryNotificationDispatcher dispatcher =
          MemoryNotificationDispatcher();
      final ReminderController reminders = ReminderController(
        preferences: MemoryPreferenceStore(),
        notificationDispatcher: dispatcher,
      );
      await reminders.load();

      final TonightController tonight = TonightController(
        dataSource: _EmptyTonightDataSource(),
        clock: () => now,
      );
      addTearDown(tonight.dispose);

      await tester.pumpWidget(
        StarNoteApp(
          localeController: LocaleController(const Locale('en')),
          displayController: DisplayController(
            null,
            const DisplaySettings(weatherForecastEnabled: false),
          ),
          siteController: sites,
          equipmentController: equipment,
          reminderController: reminders,
          home: TonightPage(
            controller: tonight,
            now: now,
            liveNow: false,
            solarEventsProvider: (ObservingSite _, DateTime nowUtc) =>
                _dueEclipseEvents(nowUtc),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(reminders.items, isNotEmpty);
      expect(dispatcher.shown, isEmpty);
    },
  );
}
