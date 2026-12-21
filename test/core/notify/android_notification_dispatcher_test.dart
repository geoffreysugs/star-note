import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/notify/notify.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = AndroidNotificationDispatcher.defaultChannel;

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('AndroidNotificationDispatcher', () {
    test('reports unsupported and skips channel calls when disabled', () async {
      final List<MethodCall> calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            calls.add(call);
            return 'granted';
          });

      const AndroidNotificationDispatcher dispatcher =
          AndroidNotificationDispatcher(supportedOverride: false);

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
          const NotificationPayload(id: 'n1', title: 'T', body: 'B'),
        ),
        isFalse,
      );
      await dispatcher.cancel('n1');
      await dispatcher.cancelAll();
      expect(calls, isEmpty);
    });

    test('maps checkPermission and requestPermission responses', () async {
      String? nextResponse = 'granted';
      final List<String> methods = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            methods.add(call.method);
            return nextResponse;
          });

      const AndroidNotificationDispatcher dispatcher =
          AndroidNotificationDispatcher(supportedOverride: true);

      expect(
        await dispatcher.checkPermission(),
        NotificationPermissionStatus.granted,
      );
      nextResponse = 'denied';
      expect(
        await dispatcher.requestPermission(),
        NotificationPermissionStatus.denied,
      );
      nextResponse = 'permanentlyDenied';
      expect(
        await dispatcher.checkPermission(),
        NotificationPermissionStatus.permanentlyDenied,
      );
      nextResponse = 'unexpected_value';
      expect(
        await dispatcher.checkPermission(),
        NotificationPermissionStatus.denied,
      );
      expect(methods, <String>[
        'checkPermission',
        'requestPermission',
        'checkPermission',
        'checkPermission',
      ]);
    });

    test('sends full NotificationPayload on show and returns bool', () async {
      MethodCall? captured;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            captured = call;
            return true;
          });

      const AndroidNotificationDispatcher dispatcher =
          AndroidNotificationDispatcher(supportedOverride: true);
      const NotificationPayload payload = NotificationPayload(
        id: 'solar-eclipse-2027',
        title: 'Solar eclipse soon',
        body: 'Check your certified solar filter before observing.',
        channelId: NotificationPayload.solarSafetyChannelId,
        isSolarSafety: true,
      );

      final bool accepted = await dispatcher.show(payload);

      expect(accepted, isTrue);
      expect(captured?.method, 'show');
      expect(captured?.arguments, payload.toJson());
    });

    test('calls cancel and cancelAll and ignores empty cancel id', () async {
      final List<MethodCall> calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            calls.add(call);
            return null;
          });

      const AndroidNotificationDispatcher dispatcher =
          AndroidNotificationDispatcher(supportedOverride: true);

      await dispatcher.cancel('');
      await dispatcher.cancel('rem-42');
      await dispatcher.cancelAll();

      expect(calls.length, 2);
      expect(calls[0].method, 'cancel');
      expect(calls[0].arguments, <String, Object>{'id': 'rem-42'});
      expect(calls[1].method, 'cancelAll');
    });

    test('handles MissingPluginException gracefully', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            throw MissingPluginException();
          });

      const AndroidNotificationDispatcher dispatcher =
          AndroidNotificationDispatcher(supportedOverride: true);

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
          const NotificationPayload(id: 'n1', title: 'T', body: 'B'),
        ),
        isFalse,
      );
      await dispatcher.cancel('n1');
      await dispatcher.cancelAll();
    });

    test('handles PlatformException gracefully', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            throw PlatformException(code: 'busy', message: 'in progress');
          });

      const AndroidNotificationDispatcher dispatcher =
          AndroidNotificationDispatcher(supportedOverride: true);

      expect(
        await dispatcher.checkPermission(),
        NotificationPermissionStatus.denied,
      );
      expect(
        await dispatcher.requestPermission(),
        NotificationPermissionStatus.denied,
      );
      expect(
        await dispatcher.show(
          const NotificationPayload(id: 'n1', title: 'T', body: 'B'),
        ),
        isFalse,
      );
      await dispatcher.cancel('n1');
      await dispatcher.cancelAll();
    });

    test('createPlatformNotificationDispatcher returns valid backend', () {
      final SystemNotificationDispatcher dispatcher =
          createPlatformNotificationDispatcher();
      if (Platform.isAndroid) {
        expect(dispatcher, isA<AndroidNotificationDispatcher>());
        expect(dispatcher.isSupported, isTrue);
      } else if (Platform.isWindows) {
        expect(dispatcher, isA<WindowsNotificationDispatcher>());
        expect(dispatcher.isSupported, isTrue);
      } else {
        expect(dispatcher, isA<UnsupportedNotificationDispatcher>());
        expect(dispatcher.isSupported, isFalse);
      }
    });
  });
}
