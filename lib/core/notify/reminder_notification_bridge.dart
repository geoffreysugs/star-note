// Dispatches due Star Note reminders through a [SystemNotificationDispatcher]
// while recording delivered IDs in `local.notify.delivered_v1` to avoid
// duplicate notifications across refreshes and app restarts.

import 'reminder_ids.dart';
import 'reminder_models.dart';
import 'reminder_store.dart';
import 'system_notification_dispatcher.dart';

/// Builds a localized [NotificationPayload] for a single [ReminderItem].
typedef NotificationPayloadBuilder = NotificationPayload Function(
  ReminderItem item,
);

/// Outcome summary of a [ReminderNotificationBridge.dispatchDue] pass.
class NotificationDispatchResult {
  NotificationDispatchResult({
    required this.permission,
    List<String> deliveredIds = const <String>[],
    this.skippedAlreadyDelivered = 0,
    this.skippedDismissed = 0,
    this.skippedNotDue = 0,
    this.failedCount = 0,
  }) : deliveredIds = List<String>.unmodifiable(deliveredIds);

  final List<String> deliveredIds;
  final int skippedAlreadyDelivered;
  final int skippedDismissed;
  final int skippedNotDue;
  final int failedCount;
  final NotificationPermissionStatus permission;

  int get deliveredCount => deliveredIds.length;
}

/// Bridges [ReminderEngine] output to a [SystemNotificationDispatcher] with
/// persistent ID-based deduplication.
class ReminderNotificationBridge {
  ReminderNotificationBridge({required this._dispatcher, required this._store});

  final SystemNotificationDispatcher _dispatcher;
  final ReminderStore _store;

  final Set<String> _deliveredIds = <String>{};

  Set<String> get deliveredIds => Set<String>.unmodifiable(_deliveredIds);

  bool isDelivered(String id) => ReminderIds.contains(_deliveredIds, id);

  /// Records notifications posted outside this bridge (Android alarms and the
  /// background job) so they are not shown a second time.
  Future<void> markDelivered(Iterable<String> ids) async {
    final int before = _deliveredIds.length;
    _deliveredIds.addAll(ids);
    if (_deliveredIds.length != before) {
      await _store.saveDeliveredIds(_deliveredIds);
    }
  }

  /// Loads persisted delivered notification IDs from [ReminderStore], keeping
  /// those already known. Calling it again picks up what the Android
  /// background job has sent in the meantime.
  Future<Set<String>> load() async {
    _deliveredIds.addAll(await _store.loadDeliveredIds());
    return deliveredIds;
  }

  /// Dispatches every due, non-dismissed, not-yet-delivered item in [items].
  Future<NotificationDispatchResult> dispatchDue({
    required List<ReminderItem> items,
    required DateTime nowUtc,
    required NotificationPayloadBuilder payloadBuilder,
    bool enabled = true,
  }) async {
    if (!_dispatcher.isSupported) {
      return NotificationDispatchResult(
        permission: NotificationPermissionStatus.unsupported,
      );
    }
    final NotificationPermissionStatus permission = await _dispatcher
        .checkPermission();
    if (!enabled || permission != NotificationPermissionStatus.granted) {
      return NotificationDispatchResult(permission: permission);
    }

    final DateTime now = nowUtc.toUtc();
    final List<String> newlyDelivered = <String>[];
    int skippedAlreadyDelivered = 0;
    int skippedDismissed = 0;
    int skippedNotDue = 0;
    int failedCount = 0;

    for (final ReminderItem item in items) {
      if (item.isDismissed) {
        skippedDismissed++;
        continue;
      }
      // Also skips an event that ended since the rules were last evaluated.
      if (item.scheduledAtUtc.isAfter(now) ||
          ((item.expiresAtUtc ?? item.windowEndUtc)?.isBefore(now) ?? false)) {
        skippedNotDue++;
        continue;
      }
      if (isDelivered(item.id)) {
        skippedAlreadyDelivered++;
        continue;
      }
      bool ok = false;
      try {
        ok = await _dispatcher.show(payloadBuilder(item));
      } on Object {
        ok = false;
      }
      if (ok) {
        _deliveredIds.add(item.id);
        newlyDelivered.add(item.id);
      } else {
        failedCount++;
      }
    }

    if (newlyDelivered.isNotEmpty) {
      await _store.saveDeliveredIds(_deliveredIds);
    }

    return NotificationDispatchResult(
      deliveredIds: newlyDelivered,
      skippedAlreadyDelivered: skippedAlreadyDelivered,
      skippedDismissed: skippedDismissed,
      skippedNotDue: skippedNotDue,
      failedCount: failedCount,
      permission: permission,
    );
  }

  /// Cancels any active OS notification for [id].
  ///
  /// The delivered record is intentionally kept so restoring a reminder in the
  /// in-app list does not spam a duplicate system alert.
  Future<void> cancelForReminder(String id) async {
    if (!_dispatcher.isSupported) {
      return;
    }
    try {
      await _dispatcher.cancel(id);
    } on Object {
      // Best-effort cancellation; never block UI dismissal.
    }
  }

  /// Clears delivered notification history in memory and storage.
  Future<void> clearDeliveredHistory() async {
    _deliveredIds.clear();
    await _store.saveDeliveredIds(const <String>[]);
  }
}
