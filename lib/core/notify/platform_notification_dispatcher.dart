import 'dart:io' show Platform;

import 'android_notification_dispatcher.dart';
import 'system_notification_dispatcher.dart';
import 'windows_notification_dispatcher.dart';

/// Creates the default [SystemNotificationDispatcher] for the current platform.
///
/// - Android: [AndroidNotificationDispatcher] (`io.starnote/notifications`)
/// - Windows: [WindowsNotificationDispatcher] (`io.starnote/notifications`)
/// - Other platforms: [UnsupportedNotificationDispatcher]
SystemNotificationDispatcher createPlatformNotificationDispatcher() {
  if (Platform.isAndroid) {
    return const AndroidNotificationDispatcher();
  }
  if (Platform.isWindows) {
    return const WindowsNotificationDispatcher();
  }
  return const UnsupportedNotificationDispatcher();
}
