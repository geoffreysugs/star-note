import 'dart:io' show Platform;

import 'package:flutter/services.dart' show MethodChannel;

import 'method_channel_notification_dispatcher.dart';
import 'system_notification_dispatcher.dart';

/// Windows [SystemNotificationDispatcher] backed by `FlutterWindow`'s
/// `io.starnote/notifications` [MethodChannel].
///
/// Uses Win32 `Shell_NotifyIconW` tray balloon notifications directly in the
/// runner so no Flutter plugin or Windows Developer Mode symlink support is
/// required.
class WindowsNotificationDispatcher
    extends MethodChannelNotificationDispatcher {
  const WindowsNotificationDispatcher({
    MethodChannel? channel,
    this.supportedOverride,
  }) : super(channel ?? defaultChannel);

  static const MethodChannel defaultChannel =
      MethodChannelNotificationDispatcher.defaultChannel;

  /// Optional test override for [isSupported].
  final bool? supportedOverride;

  @override
  bool get isSupported => supportedOverride ?? Platform.isWindows;
}
