// Hands reminders to the operating system so they can arrive while the app is
// closed. Only Android has an implementation (`ReminderScheduler.kt`).

import 'dart:io' show Platform;

import 'package:flutter/services.dart'
    show MethodChannel, MissingPluginException, PlatformException;

import 'system_notification_dispatcher.dart';

/// One notification to post at a known time.
class ScheduledReminder {
  ScheduledReminder({
    required this.payload,
    required DateTime fireAtUtc,
    required DateTime expiresAtUtc,
  }) : fireAtUtc = fireAtUtc.toUtc(),
       expiresAtUtc = expiresAtUtc.toUtc();

  final NotificationPayload payload;
  final DateTime fireAtUtc;

  /// A delayed alarm later than this is dropped instead of shown.
  final DateTime expiresAtUtc;

  Map<String, Object?> toJson() => <String, Object?>{
    ...payload.toJson(),
    'fireAtMs': fireAtUtc.millisecondsSinceEpoch,
    'expiresAtMs': expiresAtUtc.millisecondsSinceEpoch,
  };
}

abstract interface class ReminderBackgroundScheduler {
  /// Replaces everything scheduled with [reminders] and keeps the periodic
  /// check running; when [enabled] is false, cancels both.
  Future<void> sync({
    required bool enabled,
    List<ScheduledReminder> reminders = const <ScheduledReminder>[],
  });

  /// IDs the operating system side has already posted.
  Future<Set<String>> deliveredIds();
}

class NoReminderBackgroundScheduler implements ReminderBackgroundScheduler {
  const NoReminderBackgroundScheduler();

  @override
  Future<void> sync({
    required bool enabled,
    List<ScheduledReminder> reminders = const <ScheduledReminder>[],
  }) async {}

  @override
  Future<Set<String>> deliveredIds() async => const <String>{};
}

class AndroidReminderBackgroundScheduler
    implements ReminderBackgroundScheduler {
  const AndroidReminderBackgroundScheduler();

  static const MethodChannel channel = MethodChannel('io.starnote/background');

  @override
  Future<void> sync({
    required bool enabled,
    List<ScheduledReminder> reminders = const <ScheduledReminder>[],
  }) async {
    try {
      await channel.invokeMethod<void>('sync', <String, Object?>{
        'enabled': enabled,
        'reminders': <Map<String, Object?>>[
          for (final ScheduledReminder r in reminders) r.toJson(),
        ],
      });
    } on MissingPluginException {
      // No native side (tests); nothing to schedule.
    } on PlatformException {
      // The next check tries again.
    }
  }

  @override
  Future<Set<String>> deliveredIds() async {
    try {
      final List<String>? ids = await channel.invokeListMethod<String>(
        'deliveredIds',
      );
      return <String>{...?ids};
    } on MissingPluginException {
      return const <String>{};
    } on PlatformException {
      return const <String>{};
    }
  }
}

ReminderBackgroundScheduler createReminderBackgroundScheduler() =>
    Platform.isAndroid
    ? const AndroidReminderBackgroundScheduler()
    : const NoReminderBackgroundScheduler();
