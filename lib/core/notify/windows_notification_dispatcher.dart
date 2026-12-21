import 'dart:io' show Platform;

import 'package:flutter/services.dart'
    show MethodChannel, MissingPluginException, PlatformException;

import 'system_notification_dispatcher.dart';

/// Windows [SystemNotificationDispatcher] backed by `FlutterWindow`'s
/// `io.starnote/notifications` [MethodChannel].
///
/// Uses Win32 `Shell_NotifyIconW` tray balloon notifications directly in the
/// runner so no Flutter plugin or Windows Developer Mode symlink support is
/// required.
class WindowsNotificationDispatcher implements SystemNotificationDispatcher {
  const WindowsNotificationDispatcher({
    MethodChannel? channel,
    this.supportedOverride,
  }) : _channel = channel ?? defaultChannel;

  static const MethodChannel defaultChannel = MethodChannel(
    'io.starnote/notifications',
  );

  final MethodChannel _channel;

  /// Optional test override for [isSupported].
  final bool? supportedOverride;

  @override
  bool get isSupported => supportedOverride ?? Platform.isWindows;

  @override
  Future<NotificationPermissionStatus> checkPermission() async {
    if (!isSupported) {
      return NotificationPermissionStatus.unsupported;
    }
    try {
      final String? raw = await _channel.invokeMethod<String>(
        'checkPermission',
      );
      return NotificationPermissionStatus.tryParse(raw) ??
          NotificationPermissionStatus.denied;
    } on MissingPluginException {
      return NotificationPermissionStatus.unsupported;
    } on PlatformException {
      return NotificationPermissionStatus.denied;
    }
  }

  @override
  Future<NotificationPermissionStatus> requestPermission() async {
    if (!isSupported) {
      return NotificationPermissionStatus.unsupported;
    }
    try {
      final String? raw = await _channel.invokeMethod<String>(
        'requestPermission',
      );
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
