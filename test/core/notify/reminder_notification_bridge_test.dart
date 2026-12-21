import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/notify/notify.dart';
import 'package:star_note/core/store/preference_store.dart';
import 'package:star_note/core/store/user_database.dart' show PreferenceKeys;
import 'package:star_note/features/notify/reminder_controller.dart';

NotificationPayload _simplePayload(ReminderItem item) => NotificationPayload(
  id: item.id,
  title: 'Reminder ${item.kind.name}',
  body: 'Body for ${item.id}',
  isSolarSafety:
      item.event?.kind == ReminderEventKind.solarEclipse ||
      item.event?.kind == ReminderEventKind.planetaryTransit,
);

void main() {
  final DateTime now = DateTime.utc(2026, 12, 21, 12);

  group('NotificationPayload & NotificationPermissionStatus', () {
    test('round-trips through JSON and preserves equality', () {
      const NotificationPayload payload = NotificationPayload(
        id: 'solar-eclipse:2026-08-12',
        title: 'Solar eclipse',
        body: 'Use a certified front-aperture solar filter.',
        channelId: 'custom_channel',
        isSolarSafety: true,
      );
      final NotificationPayload decoded = NotificationPayload.fromJson(
        payload.toJson(),
      );
      expect(decoded, payload);
      expect(decoded.hashCode, payload.hashCode);
      expect(decoded.toString(), contains('isSolarSafety: true'));
    });

    test('rejects invalid payload JSON', () {
      expect(
        () => NotificationPayload.fromJson('not-a-map'),
        throwsFormatException,
      );
      expect(
        () => NotificationPayload.fromJson(<String, Object?>{'id': ''}),
        throwsFormatException,
      );
    });

    test('NotificationPermissionStatus.tryParse handles known and unknown', () {
      expect(
        NotificationPermissionStatus.tryParse('granted'),
        NotificationPermissionStatus.granted,
      );
      expect(
        NotificationPermissionStatus.tryParse('permanentlyDenied'),
        NotificationPermissionStatus.permanentlyDenied,
      );
      expect(NotificationPermissionStatus.tryParse('unknown'), isNull);
      expect(NotificationPermissionStatus.tryParse(null), isNull);
    });
  });

  group('UnsupportedNotificationDispatcher', () {
    test('is supported=false and safely no-ops every method', () async {
      const UnsupportedNotificationDispatcher dispatcher =
          UnsupportedNotificationDispatcher();
      expect(dispatcher.isSupported, isFalse);
      expect(
        await dispatcher.checkPermission(),
        NotificationPermissionStatus.unsupported,
      );
      expect(
        await dispatcher.requestPermission(),
        NotificationPermissionStatus.unsupported,
      );
      expect(
        await dispatcher.show(
          const NotificationPayload(id: 'a', title: 't', body: 'b'),
        ),
        isFalse,
      );
      await dispatcher.cancel('a');
      await dispatcher.cancelAll();
    });
  });

  group('ReminderStore delivered IDs & settings compatibility', () {
    test(
      'stores delivered IDs under local.* prefix and trims oldest',
      () async {
        expect(
          ReminderPreferenceKeys.deliveredIds,
          startsWith(PreferenceKeys.localPrefix),
        );
        final MemoryPreferenceStore prefs = MemoryPreferenceStore();
        final ReminderStore store = ReminderStore(prefs);

        await store.saveDeliveredIds(<String>[
          for (int i = 0; i < ReminderStore.maxDeliveredIds + 20; i++) 'n-$i',
        ]);
        final Set<String> loaded = await store.loadDeliveredIds();
        expect(loaded, hasLength(ReminderStore.maxDeliveredIds));
        expect(loaded.contains('n-0'), isFalse);
        expect(
          loaded.contains('n-${ReminderStore.maxDeliveredIds + 19}'),
          isTrue,
        );
      },
    );

    test('falls back to empty set on corrupt delivered JSON', () async {
      final MemoryPreferenceStore prefs = MemoryPreferenceStore();
      await prefs.setString(ReminderPreferenceKeys.deliveredIds, '{bad');
      final ReminderStore store = ReminderStore(prefs);
      expect(await store.loadDeliveredIds(), isEmpty);
    });

    test(
      'systemNotificationsEnabled defaults false on legacy settings JSON',
      () {
        final ReminderRuleSettings decoded = ReminderRuleSettings.fromJson(
          <String, Object?>{'version': 1, 'clearNewMoonEnabled': true},
        );
        expect(decoded.systemNotificationsEnabled, isFalse);

        final ReminderRuleSettings updated = decoded.copyWith(
          systemNotificationsEnabled: true,
        );
        expect(
          ReminderRuleSettings.fromJson(updated.toJson())
              .systemNotificationsEnabled,
          isTrue,
        );
      },
    );
  });

  group('ReminderNotificationBridge', () {
    List<ReminderItem> sampleItems() => <ReminderItem>[
      ReminderItem(
        id: 'due-clear',
        kind: ReminderRuleKind.clearNewMoon,
        scheduledAtUtc: now.subtract(const Duration(minutes: 5)),
      ),
      ReminderItem(
        id: 'future-event',
        kind: ReminderRuleKind.eventStarting,
        scheduledAtUtc: now.add(const Duration(hours: 2)),
      ),
      ReminderItem(
        id: 'dismissed-item',
        kind: ReminderRuleKind.weatherImproving,
        scheduledAtUtc: now.subtract(const Duration(minutes: 10)),
        isDismissed: true,
      ),
    ];

    test(
      'dispatches only due non-dismissed items and deduplicates across restart',
      () async {
        final MemoryPreferenceStore prefs = MemoryPreferenceStore();
        final ReminderStore store = ReminderStore(prefs);
        final MemoryNotificationDispatcher dispatcher =
            MemoryNotificationDispatcher();

        final ReminderNotificationBridge bridge = ReminderNotificationBridge(
          dispatcher: dispatcher,
          store: store,
        );
        await bridge.load();

        final NotificationDispatchResult first = await bridge.dispatchDue(
          items: sampleItems(),
          nowUtc: now,
          payloadBuilder: _simplePayload,
        );
        expect(first.deliveredIds, <String>['due-clear']);
        expect(first.skippedNotDue, 1);
        expect(first.skippedDismissed, 1);
        expect(first.skippedAlreadyDelivered, 0);
        expect(dispatcher.shown, hasLength(1));

        // Simulate an app restart with a fresh bridge reading the same store.
        final ReminderNotificationBridge restarted = ReminderNotificationBridge(
          dispatcher: dispatcher,
          store: store,
        );
        await restarted.load();
        final NotificationDispatchResult second = await restarted.dispatchDue(
          items: sampleItems(),
          nowUtc: now,
          payloadBuilder: _simplePayload,
        );
        expect(second.deliveredCount, 0);
        expect(second.skippedAlreadyDelivered, 1);
        expect(dispatcher.shown, hasLength(1));
      },
    );

    test('skips dispatch when disabled or permission not granted', () async {
      final MemoryNotificationDispatcher dispatcher =
          MemoryNotificationDispatcher(
            permission: NotificationPermissionStatus.denied,
          );
      final ReminderNotificationBridge bridge = ReminderNotificationBridge(
        dispatcher: dispatcher,
        store: ReminderStore(MemoryPreferenceStore()),
      );

      final NotificationDispatchResult denied = await bridge.dispatchDue(
        items: sampleItems(),
        nowUtc: now,
        payloadBuilder: _simplePayload,
      );
      expect(denied.deliveredCount, 0);
      expect(denied.permission, NotificationPermissionStatus.denied);

      dispatcher.permission = NotificationPermissionStatus.granted;
      final NotificationDispatchResult disabled = await bridge.dispatchDue(
        items: sampleItems(),
        nowUtc: now,
        payloadBuilder: _simplePayload,
        enabled: false,
      );
      expect(disabled.deliveredCount, 0);
      expect(dispatcher.shown, isEmpty);
    });

    test(
      'counts show failure and exception without recording as delivered',
      () async {
        final MemoryNotificationDispatcher dispatcher =
            MemoryNotificationDispatcher(shouldFailShow: true);
        final ReminderNotificationBridge bridge = ReminderNotificationBridge(
          dispatcher: dispatcher,
          store: ReminderStore(MemoryPreferenceStore()),
        );

        final NotificationDispatchResult failed = await bridge.dispatchDue(
          items: sampleItems(),
          nowUtc: now,
          payloadBuilder: _simplePayload,
        );
        expect(failed.deliveredCount, 0);
        expect(failed.failedCount, 1);
        expect(bridge.isDelivered('due-clear'), isFalse);

        dispatcher
          ..shouldFailShow = false
          ..throwOnShow = true;
        final NotificationDispatchResult threw = await bridge.dispatchDue(
          items: sampleItems(),
          nowUtc: now,
          payloadBuilder: _simplePayload,
        );
        expect(threw.deliveredCount, 0);
        expect(threw.failedCount, 1);
        expect(bridge.isDelivered('due-clear'), isFalse);
      },
    );

    test('cancelForReminder preserves delivered history; clearDeliveredHistory resets it', () async {
      final MemoryNotificationDispatcher dispatcher =
          MemoryNotificationDispatcher();
      final ReminderNotificationBridge bridge = ReminderNotificationBridge(
        dispatcher: dispatcher,
        store: ReminderStore(MemoryPreferenceStore()),
      );

      await bridge.dispatchDue(
        items: sampleItems(),
        nowUtc: now,
        payloadBuilder: _simplePayload,
      );
      await bridge.cancelForReminder('due-clear');
      expect(dispatcher.cancelledIds, <String>['due-clear']);
      expect(bridge.isDelivered('due-clear'), isTrue);

      await bridge.clearDeliveredHistory();
      expect(bridge.deliveredIds, isEmpty);
    });
  });

  group('ReminderController notification integration', () {
    test(
      'requests permission when enabling and blocks when permanently denied',
      () async {
        final MemoryNotificationDispatcher dispatcher =
            MemoryNotificationDispatcher(
              permission: NotificationPermissionStatus.denied,
              requestResult: NotificationPermissionStatus.granted,
            );
        final ReminderController controller = ReminderController(
          preferences: MemoryPreferenceStore(),
          notificationDispatcher: dispatcher,
        );
        await controller.load();

        expect(controller.systemNotificationsEnabled, isFalse);
        final bool enabled = await controller.setSystemNotificationsEnabled(
          true,
        );
        expect(enabled, isTrue);
        expect(dispatcher.requestCalls, 1);
        expect(controller.systemNotificationsEnabled, isTrue);

        final MemoryNotificationDispatcher blockedDispatcher =
            MemoryNotificationDispatcher(
              permission: NotificationPermissionStatus.permanentlyDenied,
            );
        final ReminderController blocked = ReminderController(
          preferences: MemoryPreferenceStore(),
          notificationDispatcher: blockedDispatcher,
        );
        await blocked.load();
        expect(await blocked.setSystemNotificationsEnabled(true), isFalse);
        expect(blocked.systemNotificationsEnabled, isFalse);
        expect(blockedDispatcher.requestCalls, 0);
      },
    );

    test(
      'dispatches due items, cancels on dismiss, and sends test notification',
      () async {
        final MemoryNotificationDispatcher dispatcher =
            MemoryNotificationDispatcher();
        final ReminderController controller = ReminderController(
          preferences: MemoryPreferenceStore(),
          notificationDispatcher: dispatcher,
          clock: () => now,
        );
        await controller.load();
        await controller.setSystemNotificationsEnabled(true);

        controller.evaluate(
          ReminderEvaluationInput(
            nowUtc: now,
            events: <UpcomingEventInput>[
              UpcomingEventInput(
                id: 'eclipse-1',
                kind: ReminderEventKind.solarEclipse,
                startsAtUtc: now.add(const Duration(minutes: 30)),
                eclipseKind: 'partial',
              ),
            ],
          ),
        );

        final NotificationDispatchResult result = await controller
            .dispatchDueNotifications(
              payloadBuilder: _simplePayload,
              nowUtc: now,
            );
        expect(result.deliveredIds, <String>['event:eclipse-1']);
        expect(dispatcher.shown.single.isSolarSafety, isTrue);

        await controller.dismiss('event:eclipse-1');
        expect(dispatcher.cancelledIds, <String>['event:eclipse-1']);

        final bool testSent = await controller.sendTestNotification(
          title: 'Test',
          body: 'Hello',
        );
        expect(testSent, isTrue);
        expect(dispatcher.shown.last.id, ReminderController.testNotificationId);
      },
    );
  });
}
