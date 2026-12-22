import 'dart:io' show Platform;

import 'package:flutter/services.dart' show MethodChannel;

import 'method_channel_notification_dispatcher.dart';
import 'system_notification_dispatcher.dart';

/// Android [SystemNotificationDispatcher] backed by `MainActivity`'s
/// `io.starnote/notifications` [MethodChannel].
///
/// Implemented directly on Android's `NotificationManager` and
/// `NotificationChannel` APIs so no Flutter plugin is required (avoiding
/// Windows Developer Mode symlink requirements).
class AndroidNotificationDispatcher
    extends MethodChannelNotificationDispatcher {
  const AndroidNotificationDispatcher({
    MethodChannel? channel,
    this.supportedOverride,
  }) : super(channel ?? defaultChannel);

  static const MethodChannel defaultChannel =
      MethodChannelNotificationDispatcher.defaultChannel;

  /// Optional test override for [isSupported].
  final bool? supportedOverride;

  @override
  bool get isSupported => supportedOverride ?? Platform.isAndroid;
}
