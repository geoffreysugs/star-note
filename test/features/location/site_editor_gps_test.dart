import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/geo/device_location.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/geo/time_zone_grid.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/settings/display_store.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/location/site_editor_page.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

final TimeZoneGrid _grid = TimeZoneGrid.parse(
  File('assets/geo/timezones.bin').readAsBytesSync(),
);

class _FakeDeviceLocationService implements DeviceLocationService {
  _FakeDeviceLocationService({
    this.isSupported = true,
    this.permission = LocationPermissionState.denied,
    this.requestResult = LocationPermissionState.granted,
    this.positionResult = const DeviceLocationResult.ok(
      DevicePosition(
        latitudeDeg: 24.1372,
        longitudeDeg: 121.2756,
        elevationM: 3275.0,
      ),
    ),
  });

  @override
  bool isSupported;

  LocationPermissionState permission;
  LocationPermissionState requestResult;
  DeviceLocationResult positionResult;
  Completer<DeviceLocationResult>? pendingPosition;

  int checkCalls = 0;
  int requestCalls = 0;
  int positionCalls = 0;
  int openAppSettingsCalls = 0;
  int openLocationSettingsCalls = 0;

  @override
  Future<LocationPermissionState> checkPermission() async {
    checkCalls++;
    return permission;
  }

  @override
  Future<LocationPermissionState> requestPermission() async {
    requestCalls++;
    permission = requestResult;
    return requestResult;
  }

  @override
  Future<DeviceLocationResult> currentPosition({
    Duration timeout = const Duration(seconds: 15),
  }) {
    positionCalls++;
    final Completer<DeviceLocationResult>? completer = pendingPosition;
    if (completer != null) {
      return completer.future;
    }
    return Future<DeviceLocationResult>.value(positionResult);
  }

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalls++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    openLocationSettingsCalls++;
    return true;
  }
}

void main() {
  late SiteController sites;

  setUp(() async {
    sites = SiteController(MemorySiteStore(), newId: () => 'gps-site');
    await sites.load();
  });

  tearDown(() => sites.dispose());

  Future<void> pumpEditor(
    WidgetTester tester, {
    required DeviceLocationService gps,
    ObservingSite? site,
    Locale? locale,
    DisplaySettings settings = const DisplaySettings(),
    Key? repaintKey,
  }) async {
    final LocaleController? lc = locale == null
        ? null
        : LocaleController(locale);
    final DisplayController display = DisplayController(
      MemoryDisplayStore(),
      settings,
    );
    if (lc != null) {
      addTearDown(lc.dispose);
    }
    addTearDown(display.dispose);

    Widget editor = SiteEditorPage(
      site: site,
      now: DateTime.utc(2026, 12, 14, 12),
    );
    if (repaintKey != null) {
      editor = RepaintBoundary(key: repaintKey, child: editor);
    }

    await tester.pumpWidget(
      StarNoteApp(
        siteController: sites,
        timeZones: TimeZoneGridSource.ready(_grid),
        deviceLocation: gps,
        localeController: lc,
        displayController: display,
        home: editor,
      ),
    );
    await tester.pumpAndSettle();
  }

  TextField textField(WidgetTester tester, SiteField f) =>
      tester.widget<TextField>(find.byKey(ValueKey<SiteField>(f)));

  testWidgets('hides GPS button when platform is unsupported (Windows)', (
    WidgetTester tester,
  ) async {
    final _FakeDeviceLocationService gps = _FakeDeviceLocationService(
      isSupported: false,
    );
    await pumpEditor(tester, gps: gps);

    expect(find.byKey(const ValueKey<String>('useGps')), findsNothing);
    expect(find.byKey(const ValueKey<String>('findPlace')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('pickOnMap')), findsOneWidget);
  });

  testWidgets(
    'shows permission rationale before asking OS and respects Cancel',
    (WidgetTester tester) async {
      final _FakeDeviceLocationService gps = _FakeDeviceLocationService();
      await pumpEditor(tester, gps: gps);

      await tester.tap(find.byKey(const ValueKey<String>('useGps')));
      await tester.pumpAndSettle();

      expect(find.text('Location permission'), findsOneWidget);
      expect(find.textContaining('never uploaded'), findsOneWidget);
      expect(gps.requestCalls, 0);

      await tester.tap(
        find.byKey(const ValueKey<String>('gpsRationaleCancel')),
      );
      await tester.pumpAndSettle();

      expect(gps.requestCalls, 0);
      expect(gps.positionCalls, 0);
      expect(find.byKey(const ValueKey<String>('gpsNotice')), findsNothing);
    },
  );

  testWidgets(
    'continuing rationale and granting permission fills coordinates, elevation, and zone',
    (WidgetTester tester) async {
      final _FakeDeviceLocationService gps = _FakeDeviceLocationService();
      await pumpEditor(tester, gps: gps);

      await tester.tap(find.byKey(const ValueKey<String>('useGps')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('gpsRationaleContinue')),
      );
      await tester.pumpAndSettle();

      expect(gps.requestCalls, 1);
      expect(gps.positionCalls, 1);
      expect(textField(tester, SiteField.latitude).controller!.text, '24.1372');
      expect(
        textField(tester, SiteField.longitude).controller!.text,
        '121.2756',
      );
      expect(textField(tester, SiteField.elevation).controller!.text, '3275');
      expect(find.textContaining('Asia/Taipei'), findsOneWidget);
      expect(
        find.textContaining('Coordinates and elevation filled from GPS'),
        findsOneWidget,
      );
    },
  );

  testWidgets('denying permission shows inline guidance without crashing', (
    WidgetTester tester,
  ) async {
    final _FakeDeviceLocationService gps = _FakeDeviceLocationService(
      requestResult: LocationPermissionState.denied,
    );
    await pumpEditor(tester, gps: gps);

    await tester.tap(find.byKey(const ValueKey<String>('useGps')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('gpsRationaleContinue')),
    );
    await tester.pumpAndSettle();

    expect(gps.requestCalls, 1);
    expect(gps.positionCalls, 0);
    expect(find.byKey(const ValueKey<String>('gpsNotice')), findsOneWidget);
    expect(
      find.textContaining('Location permission was not granted'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('gpsOpenAppSettings')),
      findsNothing,
    );
  });

  testWidgets(
    'permanently denied permission shows app settings shortcut that opens settings',
    (WidgetTester tester) async {
      final _FakeDeviceLocationService gps = _FakeDeviceLocationService(
        requestResult: LocationPermissionState.permanentlyDenied,
      );
      await pumpEditor(tester, gps: gps);

      await tester.tap(find.byKey(const ValueKey<String>('useGps')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('gpsRationaleContinue')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('gpsNotice')), findsOneWidget);
      expect(
        find.textContaining('turned off in Android settings'),
        findsOneWidget,
      );
      final Finder settingsButton = find.byKey(
        const ValueKey<String>('gpsOpenAppSettings'),
      );
      expect(settingsButton, findsOneWidget);

      await tester.tap(settingsButton);
      await tester.pumpAndSettle();
      expect(gps.openAppSettingsCalls, 1);
    },
  );

  testWidgets(
    'already granted permission skips rationale, shows locating state, and handles approximate/no-elevation fix',
    (WidgetTester tester) async {
      final Completer<DeviceLocationResult> pending =
          Completer<DeviceLocationResult>();
      final _FakeDeviceLocationService gps = _FakeDeviceLocationService(
        permission: LocationPermissionState.granted,
      )..pendingPosition = pending;

      await pumpEditor(tester, gps: gps);

      await tester.tap(find.byKey(const ValueKey<String>('useGps')));
      await tester.pump();

      expect(find.text('Location permission'), findsNothing);
      expect(find.text('Locating…'), findsOneWidget);
      expect(gps.requestCalls, 0);
      expect(gps.positionCalls, 1);

      pending.complete(
        const DeviceLocationResult.ok(
          DevicePosition(
            latitudeDeg: 25.033,
            longitudeDeg: 121.565,
            approximate: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Use current location'), findsOneWidget);
      expect(textField(tester, SiteField.latitude).controller!.text, '25.033');
      expect(
        textField(tester, SiteField.longitude).controller!.text,
        '121.565',
      );
      expect(textField(tester, SiteField.elevation).controller!.text, isEmpty);
      expect(
        find.textContaining('Approximate coordinates filled'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'clears previous elevation when editing an existing site and GPS omits elevation',
    (WidgetTester tester) async {
      final ObservingSite existing = ObservingSite(
        id: 'hehuan',
        name: 'Hehuanshan',
        latitudeDeg: 24.1372,
        longitudeDeg: 121.2756,
        elevationM: 3000,
        timeZoneId: 'Asia/Taipei',
      );
      final _FakeDeviceLocationService gps = _FakeDeviceLocationService(
        permission: LocationPermissionState.granted,
        positionResult: const DeviceLocationResult.ok(
          DevicePosition(latitudeDeg: 25.033, longitudeDeg: 121.565),
        ),
      );
      await pumpEditor(tester, gps: gps, site: existing);

      expect(textField(tester, SiteField.elevation).controller!.text, '3000');

      await tester.tap(find.byKey(const ValueKey<String>('useGps')));
      await tester.pumpAndSettle();

      expect(textField(tester, SiteField.latitude).controller!.text, '25.033');
      expect(
        textField(tester, SiteField.longitude).controller!.text,
        '121.565',
      );
      expect(textField(tester, SiteField.elevation).controller!.text, isEmpty);
      expect(find.textContaining('Elevation was not reported'), findsOneWidget);
    },
  );

  testWidgets(
    'disabled location service shows notice with location settings action',
    (WidgetTester tester) async {
      final _FakeDeviceLocationService gps = _FakeDeviceLocationService(
        permission: LocationPermissionState.granted,
        positionResult: const DeviceLocationResult.failed(
          DeviceLocationFailureKind.serviceDisabled,
        ),
      );
      await pumpEditor(tester, gps: gps);

      await tester.tap(find.byKey(const ValueKey<String>('useGps')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('gpsNotice')), findsOneWidget);
      expect(
        find.textContaining('Location services are turned off'),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('gpsOpenLocationSettings')),
      );
      await tester.pumpAndSettle();
      expect(gps.openLocationSettingsCalls, 1);
    },
  );

  testWidgets('timeout shows calm recovery notice in zh_TW', (
    WidgetTester tester,
  ) async {
    final _FakeDeviceLocationService gps = _FakeDeviceLocationService(
      permission: LocationPermissionState.granted,
      positionResult: const DeviceLocationResult.failed(
        DeviceLocationFailureKind.timeout,
      ),
    );
    await pumpEditor(
      tester,
      gps: gps,
      locale: const Locale.fromSubtags(languageCode: 'zh', countryCode: 'TW'),
    );

    await tester.tap(find.byKey(const ValueKey<String>('useGps')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('gpsNotice')), findsOneWidget);
    expect(find.textContaining('沒有收到定位訊號'), findsOneWidget);
  });

  testWidgets(
    'red-light mode has zero green/blue pixels and zero overflow at 360dp and 1440px',
    (WidgetTester tester) async {
      final _FakeDeviceLocationService gps = _FakeDeviceLocationService(
        permission: LocationPermissionState.permanentlyDenied,
      );

      for (final Size size in <Size>[
        const Size(360, 740),
        const Size(1440, 900),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final GlobalKey repaintKey = GlobalKey();
        await pumpEditor(
          tester,
          gps: gps,
          settings: const DisplaySettings(
            appearance: Appearance.red,
            textSize: TextSizeMode.extraLarge,
          ),
          repaintKey: repaintKey,
        );

        await tester.tap(find.byKey(const ValueKey<String>('useGps')));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('gpsNotice')), findsOneWidget);
        expect(tester.takeException(), isNull);

        if (size.width == 360) {
          final Uint8List? rgba = await tester.runAsync<Uint8List?>(() async {
            final RenderRepaintBoundary boundary =
                repaintKey.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final ui.Image image = await boundary.toImage();
            final ByteData? bytes = await image.toByteData();
            image.dispose();
            return bytes?.buffer.asUint8List();
          });
          expect(rgba, isNotNull);
          int nonRedPixels = 0;
          for (int i = 0; i < rgba!.length; i += 4) {
            if (rgba[i + 1] != 0 || rgba[i + 2] != 0) {
              nonRedPixels++;
            }
          }
          expect(
            nonRedPixels,
            0,
            reason: 'Red-light mode must have G=0 and B=0 on every pixel',
          );
        }
      }
    },
  );
}
