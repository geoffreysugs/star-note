import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/device_location.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('io.starnote/location_test');
  late List<MethodCall> calls;

  void setHandler(Future<Object?>? Function(MethodCall call)? handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, handler);
  }

  setUp(() {
    calls = <MethodCall>[];
    setHandler(null);
  });

  tearDown(() {
    setHandler(null);
  });

  group('AndroidDeviceLocationService when unsupported', () {
    const AndroidDeviceLocationService service = AndroidDeviceLocationService(
      channel: channel,
      supportedOverride: false,
    );

    test('never invokes platform channel and reports unsupported', () async {
      setHandler((MethodCall call) async {
        calls.add(call);
        return null;
      });

      expect(service.isSupported, isFalse);
      expect(await service.checkPermission(), LocationPermissionState.denied);
      expect(await service.requestPermission(), LocationPermissionState.denied);
      final DeviceLocationResult res = await service.currentPosition();
      expect(res.isSuccess, isFalse);
      expect(res.failure, DeviceLocationFailureKind.unsupported);
      expect(await service.openAppSettings(), isFalse);
      expect(await service.openLocationSettings(), isFalse);
      expect(calls, isEmpty);
    });
  });

  group('AndroidDeviceLocationService permissions', () {
    const AndroidDeviceLocationService service = AndroidDeviceLocationService(
      channel: channel,
      supportedOverride: true,
    );

    test('parses granted, denied, permanentlyDenied, and unknown', () async {
      String reply = 'granted';
      setHandler((MethodCall call) async {
        calls.add(call);
        return reply;
      });

      expect(await service.checkPermission(), LocationPermissionState.granted);
      reply = 'denied';
      expect(await service.checkPermission(), LocationPermissionState.denied);
      reply = 'permanentlyDenied';
      expect(
        await service.requestPermission(),
        LocationPermissionState.permanentlyDenied,
      );
      reply = 'unexpected';
      expect(await service.requestPermission(), LocationPermissionState.denied);
      expect(calls.map((MethodCall c) => c.method), <String>[
        'checkPermission',
        'checkPermission',
        'requestPermission',
        'requestPermission',
      ]);
    });

    test(
      'falls back to denied on PlatformException or missing plugin',
      () async {
        // Missing plugin (no handler installed).
        expect(await service.checkPermission(), LocationPermissionState.denied);
        expect(
          await service.requestPermission(),
          LocationPermissionState.denied,
        );

        setHandler((MethodCall _) async {
          throw PlatformException(code: 'busy');
        });
        expect(await service.checkPermission(), LocationPermissionState.denied);
        expect(
          await service.requestPermission(),
          LocationPermissionState.denied,
        );
      },
    );
  });

  group('AndroidDeviceLocationService currentPosition', () {
    const AndroidDeviceLocationService service = AndroidDeviceLocationService(
      channel: channel,
      supportedOverride: true,
    );

    test('parses precise position with altitude and accuracy', () async {
      setHandler((MethodCall call) async {
        calls.add(call);
        return <String, Object?>{
          'latitude': 24.1372,
          'longitude': 121.2756,
          'altitude': 3275.4,
          'accuracy': 4.5,
          'approximate': false,
        };
      });

      final DeviceLocationResult res = await service.currentPosition(
        timeout: const Duration(seconds: 12),
      );
      expect(calls.single.method, 'getCurrentPosition');
      expect(calls.single.arguments, <String, Object>{'timeoutMs': 12000});
      expect(res.isSuccess, isTrue);
      final DevicePosition pos = res.position!;
      expect(pos.latitudeDeg, closeTo(24.1372, 1e-6));
      expect(pos.longitudeDeg, closeTo(121.2756, 1e-6));
      expect(pos.elevationM, closeTo(3275.4, 1e-6));
      expect(pos.altitudeIsEllipsoidal, isFalse);
      expect(pos.accuracyM, closeTo(4.5, 1e-6));
      expect(pos.approximate, isFalse);
    });

    test('preserves altitudeIsEllipsoidal flag for WGS84 height', () async {
      setHandler((MethodCall _) async {
        return <String, Object?>{
          'latitude': 24.1372,
          'longitude': 121.2756,
          'altitude': 3295.0,
          'altitudeIsEllipsoidal': true,
          'approximate': false,
        };
      });

      final DeviceLocationResult res = await service.currentPosition();
      expect(res.isSuccess, isTrue);
      expect(res.position!.elevationM, closeTo(3295.0, 1e-6));
      expect(res.position!.altitudeIsEllipsoidal, isTrue);
    });

    test(
      'parses approximate position without altitude and drops bogus altitude',
      () async {
        setHandler((MethodCall _) async {
          return <String, Object?>{
            'latitude': 25.033,
            'longitude': 121.565,
            'altitude': 99999.0,
            'altitudeIsEllipsoidal': true,
            'accuracy': -1.0,
            'approximate': true,
          };
        });

        final DeviceLocationResult res = await service.currentPosition();
        expect(res.isSuccess, isTrue);
        expect(res.position!.elevationM, isNull);
        expect(res.position!.altitudeIsEllipsoidal, isFalse);
        expect(res.position!.accuracyM, isNull);
        expect(res.position!.approximate, isTrue);
      },
    );

    test('rejects invalid coordinates as unavailable', () async {
      setHandler((MethodCall _) async {
        return <String, Object?>{'latitude': 95.0, 'longitude': 121.0};
      });
      final DeviceLocationResult res = await service.currentPosition();
      expect(res.isSuccess, isFalse);
      expect(res.failure, DeviceLocationFailureKind.unavailable);
    });

    test('maps platform error codes and MissingPluginException', () async {
      final DeviceLocationResult missing = await service.currentPosition();
      expect(missing.failure, DeviceLocationFailureKind.unsupported);

      final Map<String, DeviceLocationFailureKind> cases =
          <String, DeviceLocationFailureKind>{
            'permission_denied': DeviceLocationFailureKind.permissionDenied,
            'permission_permanently_denied':
                DeviceLocationFailureKind.permissionPermanentlyDenied,
            'service_disabled': DeviceLocationFailureKind.serviceDisabled,
            'timeout': DeviceLocationFailureKind.timeout,
            'other_error': DeviceLocationFailureKind.unavailable,
          };

      for (final MapEntry<String, DeviceLocationFailureKind> entry
          in cases.entries) {
        setHandler((MethodCall _) async {
          throw PlatformException(code: entry.key);
        });
        final DeviceLocationResult res = await service.currentPosition();
        expect(res.isSuccess, isFalse);
        expect(res.failure, entry.value, reason: entry.key);
      }
    });
  });

  group('AndroidDeviceLocationService settings shortcuts', () {
    const AndroidDeviceLocationService service = AndroidDeviceLocationService(
      channel: channel,
      supportedOverride: true,
    );

    test('invokes openAppSettings and openLocationSettings', () async {
      setHandler((MethodCall call) async {
        calls.add(call);
        return true;
      });
      expect(await service.openAppSettings(), isTrue);
      expect(await service.openLocationSettings(), isTrue);
      expect(calls.map((MethodCall c) => c.method), <String>[
        'openAppSettings',
        'openLocationSettings',
      ]);

      setHandler((MethodCall _) async {
        throw PlatformException(code: 'failed');
      });
      expect(await service.openAppSettings(), isFalse);
      expect(await service.openLocationSettings(), isFalse);
    });
  });
}
