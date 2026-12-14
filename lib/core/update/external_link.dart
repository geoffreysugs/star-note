import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';

import 'update_settings.dart';

/// Opens validated external `https://` links in the system browser via a
/// lightweight platform channel (`io.starnote/links`), avoiding Flutter
/// plugins that require Windows Developer Mode symlinks.
class ExternalLinkOpener {
  const ExternalLinkOpener({MethodChannel? channel, this.customLauncher})
    : _channel = channel ?? defaultChannel;

  static const MethodChannel defaultChannel = MethodChannel(
    'io.starnote/links',
  );

  final MethodChannel _channel;
  final Future<bool> Function(Uri uri)? customLauncher;

  /// Whether this platform has a native handler for [defaultChannel].
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.android);

  /// Opens [uri] in the system browser if and only if it is a valid `https://`
  /// URL with a non-empty host and no embedded credentials.
  ///
  /// Returns `true` if the OS accepted the launch request, `false` otherwise.
  Future<bool> openHttpsUrl(Uri uri) async {
    final Uri? validated = UpdateUrlValidator.tryParseHttps(uri.toString());
    if (validated == null) {
      return false;
    }
    final Future<bool> Function(Uri)? custom = customLauncher;
    if (custom != null) {
      return custom(validated);
    }
    if (!isSupported) {
      return false;
    }
    try {
      final bool? opened = await _channel.invokeMethod<bool>(
        'openExternalUrl',
        <String, Object>{'url': validated.toString()},
      );
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
