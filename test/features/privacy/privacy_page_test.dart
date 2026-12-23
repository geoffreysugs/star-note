import 'dart:async' show unawaited;
import 'dart:convert' show utf8;
import 'dart:io' show FileSystemException;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart' show MethodCall, MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/export/export.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/privacy/privacy.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/store/preference_store.dart';
import 'package:star_note/features/privacy/privacy_controller.dart';
import 'package:star_note/features/privacy/privacy_page.dart';
import 'package:star_note/features/privacy/share_list_dialog.dart';
import 'package:star_note/features/privacy/share_list_picker.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tonight/export_dialog.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';
import 'package:star_note/ui/theme/palette.dart';

void main() {
  ObservingSite sampleSite() => ObservingSite(
    id: 'home',
    name: 'Private Rooftop',
    latitudeDeg: 25.0339,
    longitudeDeg: 121.5645,
    elevationM: 42,
    timeZoneId: 'Asia/Taipei',
  );

  SharedObservingList sampleSharedList({
    ShareLocationPrivacy privacy = ShareLocationPrivacy.omit,
  }) => SharedObservingList(
    title: 'Orion Weekend',
    eveningDateIso: '2026-12-20',
    createdAtUtc: DateTime.utc(2026, 12, 20, 10),
    locationPrivacy: privacy,
    site: privacy.coordinatePrecision == null
        ? null
        : SharedListSite.fromObservingSite(
            sampleSite(),
            privacy.coordinatePrecision!,
          ),
    note: 'Meet at 20:00.',
    items: <SharedListItem>[
      SharedListItem(
        order: 1,
        designation: 'M42',
        name: 'Orion Nebula',
        objectType: 'Emission nebula',
        constellation: 'Ori',
        magnitude: 4.0,
        raDeg: 83.8221,
        decDeg: -5.3911,
        scheduledWindow: '21:10–21:40',
        score: 91,
      ),
    ],
  );

  TonightPlan minimalPlan(ObservingSite site) => TonightPlanner.build(
    site: site,
    eveningDate: const LocalDate(2026, 12, 20),
    darkSky: SkyBrightness.fromBortle(3),
    instrument: Instrument.telescope(apertureMm: 80),
    candidates: const <CatalogCandidate>[
      CatalogCandidate(
        id: 'NGC1976',
        designation: 'M42',
        secondaryDesignation: 'NGC 1976',
        englishName: 'Orion Nebula',
        chineseName: '獵戶座大星雲',
        category: TargetCategory.nebula,
        dsoType: 'HII',
        constellation: 'Ori',
        raHours: 5.588,
        decDeg: -5.391,
        photometry: TargetPhotometry(
          magnitude: 4.0,
          majorArcmin: 85,
          minorArcmin: 60,
        ),
        messierNumber: 42,
      ),
    ],
  );

  Widget wrapApp({
    required Widget home,
    PrivacyController? privacyController,
    DisplayController? displayController,
    Locale? locale,
    bool accountsEnabled = false,
  }) => StarNoteApp(
    accountsEnabled: accountsEnabled,
    localeController: LocaleController(locale ?? const Locale('en')),
    privacyController: privacyController,
    displayController: displayController,
    home: home,
  );

  testWidgets(
    'PrivacyPage renders defaults, privacy notice, and updates fuzzing',
    (WidgetTester tester) async {
      final MemoryPreferenceStore prefs = MemoryPreferenceStore();
      final PrivacyController privacy = PrivacyController(preferences: prefs);
      await privacy.load();

      await tester.pumpWidget(
        wrapApp(
          home: const PrivacyPage(),
          privacyController: privacy,
          accountsEnabled: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('privacy-sync-section')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('privacy-notice-section')),
        findsOneWidget,
      );
      expect(privacy.settings.fuzzSyncCoordinates, isTrue);
      expect(
        privacy.settings.syncCoordinatePrecision,
        CoordinatePrecision.approx10km,
      );
      expect(privacy.settings.shareLocationPrivacy, ShareLocationPrivacy.omit);

      // Preview shows 10 km rounding for Taipei sample coordinate.
      final Text preview10 = tester.widget<Text>(
        find.byKey(const ValueKey<String>('privacy-fuzz-preview')),
      );
      expect(preview10.data, contains('25.0°N, 121.6°E'));

      // Switch sync precision to ~50 km.
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-sync-precision-approx50km')),
      );
      await tester.pumpAndSettle();
      expect(
        privacy.settings.syncCoordinatePrecision,
        CoordinatePrecision.approx50km,
      );

      // Persisted in PreferenceStore.
      final PrivacySettings reloaded = await PrivacySettingsStore(prefs).load();
      expect(reloaded.syncCoordinatePrecision, CoordinatePrecision.approx50km);
      expect(
        find.byKey(const ValueKey<String>('privacy-reupload-hint')),
        findsOneWidget,
      );
      expect(find.textContaining('Sign-in is optional'), findsOneWidget);
      expect(
        find.textContaining('identitytoolkit.googleapis.com'),
        findsOneWidget,
      );
      expect(find.textContaining('firestore.googleapis.com'), findsOneWidget);
      for (final Locale locale in const <Locale>[
        Locale('en'),
        Locale('zh'),
        Locale('zh', 'TW'),
      ]) {
        expect(
          lookupAppLocalizations(locale).privacyNoticeNetworkBody,
          contains('firestore.googleapis.com'),
        );
      }
    },
  );

  test('network notice names every data source the app downloads from', () {
    for (final Locale locale in const <Locale>[
      Locale('en'),
      Locale('zh'),
      Locale('zh', 'TW'),
    ]) {
      final AppLocalizations l10n = lookupAppLocalizations(locale);
      for (final String body in <String>[
        l10n.privacyNoticeNetworkBody,
        l10n.privacyNoticeNetworkBodyLocal,
      ]) {
        for (final String source in const <String>[
          'Open-Meteo',
          'Nominatim',
          'OpenStreetMap',
          'NOAA',
          'SDO',
          'GONG',
          'CelesTrak',
          'Minor Planet Center',
          'api.anthropic.com',
        ]) {
          expect(body, contains(source), reason: '$locale');
        }
      }
    }
  });

  testWidgets('PrivacyPage never mentions sync or sign-in while hidden', (
    WidgetTester tester,
  ) async {
    for (final Locale locale in const <Locale>[
      Locale('en'),
      Locale('zh', 'TW'),
    ]) {
      await tester.pumpWidget(
        KeyedSubtree(
          key: ValueKey<Locale>(locale),
          child: wrapApp(home: const PrivacyPage(), locale: locale),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('privacy-sync-fuzz-switch')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('privacy-share-default-omit')),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          RegExp(
            'firebase|firestore|googleapis|sync|sign|同步|登入|雲端',
            caseSensitive: false,
          ),
        ),
        findsNothing,
      );
    }
  });

  test('PrivacyController invokes onSyncPrecisionTightened only when precision becomes coarser', () async {
    int requeueCalls = 0;
    final PrivacyController controller = PrivacyController(
      initialSettings: const PrivacySettings(fuzzSyncCoordinates: false),
      onSyncPrecisionTightened: () async {
        requeueCalls++;
      },
    );

    // exact -> approx10km (coarser): triggers callback.
    await controller.setFuzzSyncCoordinates(true);
    expect(requeueCalls, 1);

    // approx10km -> approx50km (coarser): triggers callback.
    await controller.setSyncCoordinatePrecision(CoordinatePrecision.approx50km);
    expect(requeueCalls, 2);

    // approx50km -> approx1km (finer): does NOT trigger callback.
    await controller.setSyncCoordinatePrecision(CoordinatePrecision.approx1km);
    expect(requeueCalls, 2);

    // approx1km -> exact via toggle off (finer): does NOT trigger callback.
    await controller.setFuzzSyncCoordinates(false);
    expect(requeueCalls, 2);
  });

  testWidgets(
    'PrivacyPage imports shared list from file, shows detail, and deletes',
    (WidgetTester tester) async {
      final SharedObservingList sample = sampleSharedList(
        privacy: ShareLocationPrivacy.approx10km,
      );
      final MemorySharedListFileReader reader = MemorySharedListFileReader(
        <String, Uint8List>{
          '/tmp/orion.json': SharedListJsonCodec.encodeBytes(sample),
        },
      );
      final PrivacyController privacy = PrivacyController();
      await privacy.load();

      await tester.pumpWidget(
        wrapApp(
          home: PrivacyPage(fileReader: reader),
          privacyController: privacy,
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('privacy-import-button')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-import-button')),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('import-path-field')),
        '/tmp/orion.json',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('import-confirm-button')),
      );
      await tester.pumpAndSettle();

      // Automatically navigated to SharedListDetailPage.
      expect(find.text('Orion Weekend'), findsOneWidget);
      expect(find.text('M42'), findsOneWidget);
      final Text locText = tester.widget<Text>(
        find.byKey(const ValueKey<String>('shared-detail-location')),
      );
      expect(locText.data, contains('10 km'));
      expect(locText.data, isNot(contains('Private Rooftop')));

      // Pop back and verify list appears in PrivacyPage and can be removed.
      Navigator.of(tester.element(find.text('M42'))).pop();
      await tester.pumpAndSettle();
      expect(privacy.importedLists.length, 1);
      final String importedId = privacy.importedLists.single.id;
      await tester.ensureVisible(
        find.byKey(ValueKey<String>('privacy-delete-$importedId')),
      );
      await tester.tap(
        find.byKey(ValueKey<String>('privacy-delete-$importedId')),
      );
      await tester.pumpAndSettle();
      expect(privacy.importedLists, isEmpty);
    },
  );

  testWidgets(
    'Share dialog defaults to private location and writes JSON + CSV',
    (WidgetTester tester) async {
      final ObservingSite site = sampleSite();
      final TonightPlan plan = minimalPlan(site);
      final MemoryExportWriter writer = MemoryExportWriter();
      final PrivacyController privacy = PrivacyController();
      await privacy.load();

      await tester.pumpWidget(
        wrapApp(
          privacyController: privacy,
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () {
                  final AppLocalizations l10n = AppLocalizations.of(context);
                  unawaited(
                    showShareObservingListDialog(
                      context,
                      site: site,
                      eveningDateIso: plan.eveningDate.iso,
                      scheduledCount: 1,
                      currentCount: 1,
                      allVisibleCount: 1,
                      writer: writer,
                      buildSheet: (ExportScope _) => ObservingSheetData(
                        plan: plan,
                        equipmentLabel: '80mm ED',
                        scopeLabel: 'Scheduled',
                        labels: exportLabelsFromL10n(l10n),
                        generatedAtUtc: DateTime.utc(2026, 12, 20, 10),
                        rows: const <ExportTargetRow>[
                          ExportTargetRow(
                            scheduleOrder: 1,
                            designation: 'M42',
                            name: 'Orion Nebula',
                            objectType: 'Emission nebula',
                            magnitude: 4.0,
                            raJ2000: '05h 35m 17s',
                            decJ2000: '-05° 23′ 28″',
                            raDeg: 83.8221,
                            decDeg: -5.3911,
                            bestTime: '21:25',
                            altitudeDeg: 58.0,
                            azimuthDeg: 180.0,
                            compass: 'S',
                            peakAltitudeDeg: 60.0,
                            score: 92,
                          ),
                        ],
                      ),
                    ),
                  );
                },
                child: const Text('Open share'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open share'));
      await tester.pumpAndSettle();

      // Default privacy preview omits private site name and coordinates.
      final Text preview = tester.widget<Text>(
        find.byKey(const ValueKey<String>('share-location-preview')),
      );
      expect(preview.data, isNot(contains('Private Rooftop')));
      expect(preview.data, isNot(contains('25.0339')));

      // A CSV never carries a location, so its preview must not promise one.
      Future<String?> previewAfterTap(String key) async {
        final Finder target = find.byKey(ValueKey<String>(key));
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
        return tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('share-location-preview')),
            )
            .data;
      }

      expect(
        await previewAfterTap('share-privacy-approx10km'),
        isNot(preview.data),
      );
      expect(await previewAfterTap('share-format-csv'), preview.data);
      expect(await previewAfterTap('share-format-both'), isNot(preview.data));
      expect(await previewAfterTap('share-privacy-omit'), preview.data);

      await tester.tap(
        find.byKey(const ValueKey<String>('share-confirm-button')),
      );
      await tester.pumpAndSettle();

      // Both JSON and CSV files written.
      expect(writer.files.length, 2);
      final String jsonPath = writer.files.keys.firstWhere(
        (String k) => k.endsWith('.json'),
      );
      final String csvPath = writer.files.keys.firstWhere(
        (String k) => k.endsWith('.csv'),
      );
      final String jsonText = utf8.decode(writer.files[jsonPath]!);
      final String csvText = utf8.decode(writer.files[csvPath]!.sublist(3));
      expect(jsonText, isNot(contains('Private Rooftop')));
      expect(jsonText, isNot(contains('25.0339')));
      expect(jsonText, isNot(contains('"site"')));
      expect(csvText, contains('M42'));
      expect(csvText, isNot(contains('Private Rooftop')));
    },
  );

  testWidgets(
    'PrivacyPage fits 360dp at 145% text scale in zh_TW and en, and 1440px desktop',
    (WidgetTester tester) async {
      final List<FlutterErrorDetails> errors = <FlutterErrorDetails>[];
      final void Function(FlutterErrorDetails)? oldHandler =
          FlutterError.onError;
      FlutterError.onError = errors.add;
      addTearDown(() => FlutterError.onError = oldHandler);

      for (final Locale locale in const <Locale>[
        Locale('zh', 'TW'),
        Locale('en'),
      ]) {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final DisplayController display = DisplayController(
          null,
          const DisplaySettings(textSize: TextSizeMode.extraLarge),
        );
        final PrivacyController privacy = PrivacyController();
        await privacy.load();

        await tester.pumpWidget(
          wrapApp(
            home: const PrivacyPage(),
            privacyController: privacy,
            displayController: display,
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();
        expect(errors, isEmpty, reason: 'overflow at 360dp 145% ($locale)');
      }

      // Desktop 1440px.
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpAndSettle();
      expect(errors, isEmpty);
    },
  );

  testWidgets('PrivacyPage in red-light mode emits zero green or blue pixels', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final GlobalKey boundaryKey = GlobalKey();
    final DisplayController display = DisplayController(
      null,
      const DisplaySettings(appearance: Appearance.red),
    );
    final PrivacyController privacy = PrivacyController();
    await privacy.load();

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: wrapApp(
          home: const PrivacyPage(),
          privacyController: privacy,
          displayController: display,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final ByteData? rgba = await tester.runAsync<ByteData?>(() async {
      final RenderRepaintBoundary boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage();
      final ByteData? data = await image.toByteData();
      image.dispose();
      return data;
    });
    expect(rgba, isNotNull);
    final Uint8List bytes = rgba!.buffer.asUint8List();
    int nonRedPixels = 0;
    for (int i = 0; i < bytes.length; i += 4) {
      final int g = bytes[i + 1];
      final int b = bytes[i + 2];
      if (g != 0 || b != 0) {
        nonRedPixels++;
      }
    }
    expect(nonRedPixels, 0, reason: 'Red-light mode must emit zero G/B pixels');
  });

  group('NativeSharedListFilePicker', () {
    const MethodChannel channel = MethodChannel('io.starnote/media');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test(
      'maps Android bytes response, Windows path response, and cancel',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              expect(call.method, 'pickSharedList');
              return <String, Object?>{
                'name': 'club-list.json',
                'bytes': Uint8List.fromList(<int>[123, 125]),
              };
            });

        const NativeSharedListFilePicker picker = NativeSharedListFilePicker();
        final PickedSharedListFile? androidFile = await picker.pickFile();
        expect(androidFile, isNotNull);
        expect(androidFile!.displayName, 'club-list.json');
        expect(androidFile.bytes, hasLength(2));

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              final Map<Object?, Object?> args =
                  call.arguments as Map<Object?, Object?>;
              expect(args['title'], 'Import shared list');
              expect(args['filterLabel'], 'Star Note lists');
              expect(args['allFilesLabel'], 'All files');
              return <String, Object?>{'path': r'C:\lists\orion.csv'};
            });
        final PickedSharedListFile? winFile = await picker.pickFile(
          title: 'Import shared list',
          filterLabel: 'Star Note lists',
          allFilesLabel: 'All files',
        );
        expect(winFile, isNotNull);
        expect(winFile!.displayName, 'orion.csv');
        expect(winFile.path, r'C:\lists\orion.csv');

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async => null);
        expect(await picker.pickFile(), isNull);
      },
    );

    test('rejects oversize bytes returned from platform channel', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            return <String, Object?>{
              'name': 'huge.json',
              'bytes': Uint8List(32),
            };
          });
      const NativeSharedListFilePicker picker = NativeSharedListFilePicker();
      await expectLater(
        () => picker.pickFile(maxBytes: 16),
        throwsA(
          isA<SharedListPickException>().having(
            (SharedListPickException e) => e.error,
            'error',
            SharedListPickError.tooLarge,
          ),
        ),
      );
    });
  });

  testWidgets(
    'Import dialog uses native file picker button instead of path field',
    (WidgetTester tester) async {
      final SharedObservingList sample = sampleSharedList();
      final Uint8List jsonBytes = SharedListJsonCodec.encodeBytes(sample);
      final _FakeSharedListFilePicker picker = _FakeSharedListFilePicker(
        PickedSharedListFile(name: 'weekend.json', bytes: jsonBytes),
      );
      final PrivacyController privacy = PrivacyController();
      await privacy.load();

      await tester.pumpWidget(
        wrapApp(
          home: PrivacyPage(filePicker: picker),
          privacyController: privacy,
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('privacy-import-button')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-import-button')),
      );
      await tester.pumpAndSettle();

      // Manual path field is replaced by native picker button.
      expect(
        find.byKey(const ValueKey<String>('import-path-field')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('import-pick-file-button')),
        findsOneWidget,
      );

      // Importing before selecting shows validation error.
      await tester.tap(
        find.byKey(const ValueKey<String>('import-confirm-button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('import-error-text')),
        findsOneWidget,
      );

      // Choose file and import.
      await tester.tap(
        find.byKey(const ValueKey<String>('import-pick-file-button')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('weekend.json'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('import-confirm-button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Orion Weekend'), findsOneWidget);
      expect(privacy.importedLists, hasLength(1));
      expect(privacy.importedLists.single.sourceName, 'weekend.json');
    },
  );

  testWidgets(
    'Import dialog displays too-large error when picker rejects file',
    (WidgetTester tester) async {
      final _FakeSharedListFilePicker picker = _FakeSharedListFilePicker(
        null,
        error: const SharedListPickException(SharedListPickError.tooLarge),
      );
      final PrivacyController privacy = PrivacyController();
      await privacy.load();

      await tester.pumpWidget(
        wrapApp(
          home: PrivacyPage(filePicker: picker),
          privacyController: privacy,
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('privacy-import-button')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-import-button')),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('import-pick-file-button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('import-error-text')),
        findsOneWidget,
      );
      expect(find.textContaining('4 MB'), findsWidgets);
    },
  );

  testWidgets(
    'Import dialog reads Windows path picker result and handles too-large reader error',
    (WidgetTester tester) async {
      final SharedObservingList sample = sampleSharedList();
      final Uint8List csvBytes = SharedListCsvCodec.encodeBytes(sample);
      const String okPath = r'C:\lists\weekend.csv';
      const String hugePath = r'C:\lists\huge.csv';
      final _FakeSharedListFileReader reader = _FakeSharedListFileReader(
        files: <String, Uint8List>{okPath: csvBytes},
        tooLargePaths: <String>{hugePath},
      );
      final _FakeSharedListFilePicker picker = _FakeSharedListFilePicker(
        const PickedSharedListFile(path: okPath),
      );
      final PrivacyController privacy = PrivacyController();
      await privacy.load();

      await tester.pumpWidget(
        wrapApp(
          home: PrivacyPage(filePicker: picker, fileReader: reader),
          privacyController: privacy,
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('privacy-import-button')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-import-button')),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('import-pick-file-button')),
      );
      await tester.pumpAndSettle();
      expect(picker.lastFilterLabel, 'Star Note lists');
      expect(picker.lastAllFilesLabel, 'All files');
      expect(find.textContaining('weekend.csv'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('import-confirm-button')),
      );
      await tester.pumpAndSettle();

      expect(privacy.importedLists, hasLength(1));
      expect(privacy.importedLists.single.sourceName, 'weekend.csv');
      expect(find.text('weekend'), findsWidgets);

      // Navigate back to PrivacyPage and test SharedListTooLargeException from reader.
      await tester.pageBack();
      await tester.pumpAndSettle();

      picker.result = const PickedSharedListFile(path: hugePath);
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('privacy-import-button')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('privacy-import-button')),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('import-pick-file-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('import-confirm-button')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('import-error-text')),
        findsOneWidget,
      );
      expect(find.textContaining('4 MB'), findsWidgets);
    },
  );
}

class _FakeSharedListFileReader implements SharedListFileReader {
  _FakeSharedListFileReader({
    required this.files,
    this.tooLargePaths = const <String>{},
  });

  final Map<String, Uint8List> files;
  final Set<String> tooLargePaths;

  @override
  Future<Uint8List> readBytes(String path) async {
    final String key = path.trim();
    if (tooLargePaths.contains(key)) {
      throw const SharedListTooLargeException();
    }
    final Uint8List? bytes = files[key];
    if (bytes == null) {
      throw FileSystemException('File not found', path);
    }
    return Uint8List.fromList(bytes);
  }
}

class _FakeSharedListFilePicker implements SharedListFilePicker {
  _FakeSharedListFilePicker(this.result, {this.error});

  PickedSharedListFile? result;
  final SharedListPickException? error;
  String? lastFilterLabel;
  String? lastAllFilesLabel;

  @override
  bool get isSupported => true;

  @override
  Future<PickedSharedListFile?> pickFile({
    String? title,
    String? filterLabel,
    String? allFilesLabel,
    int maxBytes = SharedObservingList.maxImportBytes,
  }) async {
    lastFilterLabel = filterLabel;
    lastAllFilesLabel = allFilesLabel;
    if (error != null) {
      throw error!;
    }
    return result;
  }
}
