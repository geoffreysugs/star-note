import 'package:flutter/services.dart'
    show MethodChannel, MissingPluginException, PlatformException;

import 'system_notification_dispatcher.dart';

/// Shared [SystemNotificationDispatcher] for platforms whose runner implements
/// the `io.starnote/notifications` [MethodChannel].
///
/// Native failures degrade to safe return values instead of throwing.
/// Subclasses only decide when the platform [isSupported].
abstract class MethodChannelNotificationDispatcher
    implements SystemNotificationDispatcher {
  const MethodChannelNotificationDispatcher(this._channel);

  static const MethodChannel defaultChannel = MethodChannel(
    'io.starnote/notifications',
  );

  final MethodChannel _channel;

  @override
  Future<NotificationPermissionStatus> checkPermission() =>
      _invokePermission('checkPermission');

  @override
  Future<NotificationPermissionStatus> requestPermission() =>
      _invokePermission('requestPermission');

  Future<NotificationPermissionStatus> _invokePermission(String method) async {
    if (!isSupported) {
      return NotificationPermissionStatus.unsupported;
    }
    try {
      final String? raw = await _channel.invokeMethod<String>(method);
      return NotificationPermissionStatus.tryParse(raw) ??
          NotificationPermissionStatus.denied;
    } on MissingPluginException {
      return NotificationPermissionStatus.unsupported;
    } on PlatformException {
      return NotificationPermissionStatus.denied;
    }
  }

  @override
  Future<bool> show(NotificationPayload payload) async {
    if (!isSupported) {
      return false;
    }
    try {
      final bool? accepted = await _channel.invokeMethod<bool>(
        'show',
        payload.toJson(),
      );
      return accepted ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> cancel(String id) async {
    if (!isSupported || id.isEmpty) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('cancel', <String, Object>{'id': id});
    } on MissingPluginException {
      // Ignore when the native channel is unavailable.
    } on PlatformException {
      // Ignore transient OS notification errors.
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!isSupported) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('cancelAll');
    } on MissingPluginException {
      // Ignore when the native channel is unavailable.
    } on PlatformException {
      // Ignore transient OS notification errors.
    }
  }
}
