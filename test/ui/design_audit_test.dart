import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/account/account.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_presets.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/horizon_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/secure/secure.dart';
import 'package:star_note/core/sensors/sensors.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/solar/solar_activity.dart';
import 'package:star_note/core/solar/solar_safety.dart';
import 'package:star_note/features/account/firebase_settings_page.dart';
import 'package:star_note/features/ai/ai_guide_page.dart';
import 'package:star_note/features/ai/ai_settings_page.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/equipment/equipment_page.dart';
import 'package:star_note/features/equipment/setup_wizard_page.dart';
import 'package:star_note/features/journal/journal_achievements_page.dart';
import 'package:star_note/features/journal/journal_page.dart';
import 'package:star_note/features/location/horizon_editor_page.dart';
import 'package:star_note/features/location/horizon_scanner_page.dart';
import 'package:star_note/features/location/locations_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/location/site_editor_page.dart';
import 'package:star_note/features/notify/reminder_center_page.dart';
import 'package:star_note/features/pointer/sky_pointer_page.dart';
import 'package:star_note/features/privacy/privacy_page.dart';
import 'package:star_note/features/settings/about_page.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/display_page.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/shell/app_shell.dart';
import 'package:star_note/features/solar/solar_controller.dart';
import 'package:star_note/features/solar/solar_page.dart';
import 'package:star_note/features/spectrum/spectrum_controller.dart';
import 'package:star_note/features/spectrum/spectrum_page.dart';
import 'package:star_note/features/tonight/recommendations_page.dart';
import 'package:star_note/features/tonight/target_detail_page.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tonight/tonight_page.dart';
import 'package:star_note/features/tutorials/tutorials_page.dart';
import 'package:star_note/ui/theme/app_theme.dart';
import 'package:star_note/ui/theme/palette.dart';

class _AuditDataSource implements TonightDataSource {
  _AuditDataSource(this.candidates);

  final List<CatalogCandidate> candidates;

  @override
  Future<List<CatalogCandidate>> loadCandidates() async => candidates;

  @override
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  ) async => (brightness: SkyBrightness.fromBortle(3), covered: true);

  @override
  Future<void> dispose() async {}
}

List<CatalogCandidate> _sampleCandidates() => <CatalogCandidate>[
  CatalogCandidate.fromBody(Body.jupiter),
  const CatalogCandidate(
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
  const CatalogCandidate(
    id: 'NGC0224',
    designation: 'M31',
    secondaryDesignation: 'NGC 224',
    englishName: 'Andromeda Galaxy',
    chineseName: '仙女座大星系',
    category: TargetCategory.galaxy,
    dsoType: 'G',
    constellation: 'And',
    raHours: 0.712,
    decDeg: 41.269,
    photometry: TargetPhotometry(
      magnitude: 3.4,
      majorArcmin: 178,
      minorArcmin: 63,
    ),
    messierNumber: 31,
  ),
  const CatalogCandidate(
    id: 'M45',
    designation: 'M45',
    englishName: 'Pleiades',
    chineseName: '昴宿星團',
    category: TargetCategory.cluster,
    dsoType: 'OCl',
    constellation: 'Tau',
    raHours: 3.79,
    decDeg: 24.117,
    photometry: TargetPhotometry(
      magnitude: 1.6,
      majorArcmin: 110,
      minorArcmin: 110,
    ),
    messierNumber: 45,
  ),
];

Future<String> _diskReader(String path) =>
    Future<String>.value(File(path).readAsStringSync());

final ObservingSite _hehuanshan = ObservingSite(
  id: 'hehuan',
  name: '合歡山昆陽',
  latitudeDeg: 24.122,
  longitudeDeg: 121.273,
  elevationM: 3070,
  timeZoneId: 'Asia/Taipei',
);

final ObservingSite _taipei = ObservingSite(
  id: 'taipei',
  name: '陽明山冷水坑',
  latitudeDeg: 25.166,
  longitudeDeg: 121.564,
  elevationM: 740,
  timeZoneId: 'Asia/Taipei',
);

final DateTime _fixedNow = DateTime.utc(2026, 12, 14, 13);

HorizonProfile _sampleHorizon() {
  final List<double> alts = List<double>.generate(
    HorizonProfile.binCount,
    (int i) => (i >= 10 && i <= 24)
        ? 18.0
        : (i >= 44 && i <= 54)
        ? 12.0
        : 4.0,
  );
  return HorizonProfile(alts);
}

TonightPlan _buildSamplePlan(
  SiteController sites,
  EquipmentController equipment,
) => TonightPlanner.build(
  site: sites.value.selected!,
  eveningDate: const LocalDate(2026, 12, 14),
  instrument: equipment.value.selected!.toInstrument(),
  darkSky: SkyBrightness.fromBortle(3),
  candidates: _sampleCandidates(),
);

Future<
  ({
    SiteController sites,
    EquipmentController equipment,
    TonightController tonight,
  })
>
_buildControllers({ExperienceLevel level = ExperienceLevel.beginner}) async {
  final SiteController sites = SiteController(
    MemorySiteStore(
      SiteBook(
        sites: <ObservingSite>[_hehuanshan, _taipei],
        selectedId: _hehuanshan.id,
      ),
    ),
  );
  await sites.load();

  final EquipmentProfile dob = EquipmentPresets.dobsonian150.toProfile(
    profileId: 'dob-150',
    name: '150 mm 杜布森反射鏡',
  );
  final EquipmentProfile bino = EquipmentPresets.bino10x50.toProfile(
    profileId: 'bino-10x50',
    name: '10×50 雙筒望遠鏡',
  );

  final EquipmentController equipment = EquipmentController(
    MemoryEquipmentStore(
      EquipmentBook(
        profiles: <EquipmentProfile>[dob, bino],
        selectedId: dob.id,
        experienceLevel: level,
      ),
    ),
  );
  await equipment.load();

  final TonightController tonight = TonightController(
    dataSource: _AuditDataSource(_sampleCandidates()),
    clock: () => _fixedNow,
    useIsolate: false,
  );
  return (sites: sites, equipment: equipment, tonight: tonight);
}

Future<void> _assertPureRedPixels(
  WidgetTester tester,
  GlobalKey boundaryKey, {
  required String screenName,
}) async {
  final RenderRepaintBoundary boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final ByteData? rgba = await tester.runAsync<ByteData?>(() async {
    final ui.Image image = await boundary.toImage();
    try {
      return await image.toByteData();
    } finally {
      image.dispose();
    }
  });
  expect(rgba, isNotNull, reason: '$screenName failed to capture image');
  final Uint8List bytes = rgba!.buffer.asUint8List();
  int nonBlackRedPixels = 0;
  for (int i = 0; i < bytes.length; i += 4) {
    final int r = bytes[i];
    final int g = bytes[i + 1];
    final int b = bytes[i + 2];
    expect(
      g,
      0,
      reason: '$screenName red-light pixel at ${i ~/ 4} has green=$g',
    );
    expect(
      b,
      0,
      reason: '$screenName red-light pixel at ${i ~/ 4} has blue=$b',
    );
    if (r > 0) {
      nonBlackRedPixels++;
    }
  }
  expect(
    nonBlackRedPixels,
    greaterThan(0),
    reason: '$screenName rendered completely black',
  );
}

void main() {
  group('DESIGN.md theme & token audit', () {
    for (final Appearance appearance in Appearance.values) {
      test('$appearance: zero elevation, small radii, single accent', () {
        final ThemeData theme = AppTheme.build(appearance);
        final Palette p = Palette.of(appearance);

        expect(theme.colorScheme.primary, p.accent);
        expect(theme.colorScheme.secondary, p.accent);
        expect(theme.colorScheme.shadow.a, 0);
        expect(theme.colorScheme.surfaceTint.a, 0);

        expect(theme.appBarTheme.elevation, 0);
        expect(theme.appBarTheme.scrolledUnderElevation, 0);
        expect(theme.cardTheme.elevation, 0);
        expect(theme.dialogTheme.elevation, 0);
        expect(theme.popupMenuTheme.elevation, 0);
        expect(theme.snackBarTheme.elevation, 0);

        expect(theme.dialogTheme.backgroundColor, p.surface);
        expect(theme.popupMenuTheme.color, p.surface);
        expect(theme.snackBarTheme.backgroundColor, p.surface);

        final RoundedRectangleBorder dialogShape =
            theme.dialogTheme.shape! as RoundedRectangleBorder;
        expect(
          (dialogShape.borderRadius as BorderRadius).topLeft.x,
          lessThanOrEqualTo(4),
        );
        expect(dialogShape.side.color, p.rule);

        final RoundedRectangleBorder menuShape =
            theme.popupMenuTheme.shape! as RoundedRectangleBorder;
        expect(
          (menuShape.borderRadius as BorderRadius).topLeft.x,
          lessThanOrEqualTo(4),
        );
        expect(menuShape.side.color, p.rule);
      });
    }

    test('type scale stays within the 5 defined sizes (12/14/17/22/32)', () {
      final Set<double> allowed = <double>{12, 14, 17, 22, 32};
      final TextTheme tt = AppTheme.build(Appearance.night).textTheme;
      final List<TextStyle?> styles = <TextStyle?>[
        tt.displaySmall,
        tt.headlineMedium,
        tt.headlineSmall,
        tt.titleLarge,
        tt.titleMedium,
        tt.titleSmall,
        tt.bodyLarge,
        tt.bodyMedium,
        tt.bodySmall,
        tt.labelLarge,
        tt.labelMedium,
        tt.labelSmall,
      ];
      for (final TextStyle? s in styles) {
        expect(s?.fontSize, isIn(allowed));
      }
    });

    test('red-light ColorScheme emits zero green and blue on all slots', () {
      final ColorScheme cs = AppTheme.build(Appearance.red).colorScheme;
      final List<Color> slots = <Color>[
        cs.primary,
        cs.onPrimary,
        cs.secondary,
        cs.onSecondary,
        cs.error,
        cs.onError,
        cs.surface,
        cs.onSurface,
        cs.onSurfaceVariant,
        cs.surfaceContainerLowest,
        cs.surfaceContainerLow,
        cs.surfaceContainer,
        cs.surfaceContainerHigh,
        cs.surfaceContainerHighest,
        cs.outline,
        cs.outlineVariant,
        cs.scrim,
        cs.inverseSurface,
        cs.onInverseSurface,
        cs.inversePrimary,
      ];
      for (final Color c in slots) {
        expect(c.g, 0, reason: '$c has green channel');
        expect(c.b, 0, reason: '$c has blue channel');
      }
    });
  });

  group('DESIGN.md copy tone audit (ARB files)', () {
    // Blocks exclamation marks, emoji pictographs/emoticons (U+1F000–U+1FAFF),
    // Dingbats (U+2700–U+27BF), star/circle emoji (U+2B50, U+2B55), and emoji
    // variation selector (U+FE0F), while keeping astronomical symbols in
    // U+2600–U+26FF (e.g. ☽ U+263D, ♄ U+2644).
    final RegExp forbidden = RegExp(
      r'[!！\u{1F000}-\u{1FAFF}\u{2700}-\u{27BF}\u{2B50}\u{2B55}\u{FE0F}]',
      unicode: true,
    );

    test('forbidden pattern catches emoji and exclamation marks but allows '
        'astronomical symbols', () {
      for (final String disallowed in <String>[
        'Hello!',
        '你好！',
        '✨',
        '🌙',
        '🪐',
        '✅',
        '👉',
        '⭐',
        '⭕',
        '\u2600\uFE0F',
      ]) {
        expect(
          forbidden.hasMatch(disallowed),
          isTrue,
          reason: 'Expected "$disallowed" to be rejected',
        );
      }
      for (final String allowed in <String>['☽', '♄', '☉', '12.3° · 20:00']) {
        expect(
          forbidden.hasMatch(allowed),
          isFalse,
          reason: 'Expected "$allowed" to be allowed',
        );
      }
    });

    for (final String path in <String>[
      'lib/l10n/app_zh_TW.arb',
      'lib/l10n/app_zh.arb',
      'lib/l10n/app_en.arb',
    ]) {
      test('$path has no exclamation marks or emoji', () {
        final File file = File(path);
        final Map<String, Object?> data =
            jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
        for (final MapEntry<String, Object?> entry in data.entries) {
          if (entry.key.startsWith('@')) {
            continue;
          }
          final String value = entry.value! as String;
          expect(
            forbidden.hasMatch(value),
            isFalse,
            reason: '$path key "${entry.key}" has forbidden tone: "$value"',
          );
        }
      });
    }
  });

  group('DESIGN.md responsive layout audit (360dp phone & 1440px Windows)', () {
    for (final ({String label, Size size, Locale locale}) cfg
        in <({String label, Size size, Locale locale})>[
          (
            label: 'phone-360-zh',
            size: const Size(360, 800),
            locale: const Locale('zh', 'TW'),
          ),
          (
            label: 'phone-360-en',
            size: const Size(360, 800),
            locale: const Locale('en'),
          ),
          (
            label: 'desktop-1440-zh',
            size: const Size(1440, 900),
            locale: const Locale('zh', 'TW'),
          ),
          (
            label: 'desktop-1440-en',
            size: const Size(1440, 900),
            locale: const Locale('en'),
          ),
        ]) {
      testWidgets(
        'TonightPage & TargetDetailPage render cleanly at ${cfg.label}',
        (WidgetTester tester) async {
          tester.view.physicalSize = cfg.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final ({
            SiteController sites,
            EquipmentController equipment,
            TonightController tonight,
          })
          c = await _buildControllers();
          final LocaleController localeCtrl = LocaleController(cfg.locale);
          addTearDown(() {
            c.sites.dispose();
            c.equipment.dispose();
            c.tonight.dispose();
            localeCtrl.dispose();
          });

          await tester.pumpWidget(
            StarNoteApp(
              localeController: localeCtrl,
              siteController: c.sites,
              equipmentController: c.equipment,
              home: TonightPage(
                controller: c.tonight,
                now: _fixedNow,
                liveNow: false,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final Finder m42Finder = find.byKey(
            const ValueKey<String>('tonight-target-NGC1976'),
          );
          await tester.scrollUntilVisible(
            m42Finder,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(m42Finder, findsOneWidget);

          // Toggle to advanced mode and ensure zero overflow.
          await tester.tap(
            find.byKey(const ValueKey<String>('tonight-mode-toggle')),
          );
          await tester.pumpAndSettle();

          // Open TargetDetailPage for M42.
          await tester.ensureVisible(m42Finder);
          await tester.pumpAndSettle();
          await tester.tap(m42Finder);
          await tester.pumpAndSettle();
          expect(find.byType(TargetDetailPage), findsOneWidget);
        },
      );

      testWidgets(
        'LocationsPage, EquipmentPage, SetupWizardPage at ${cfg.label}',
        (WidgetTester tester) async {
          tester.view.physicalSize = cfg.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final ({
            SiteController sites,
            EquipmentController equipment,
            TonightController tonight,
          })
          c = await _buildControllers();
          final LocaleController localeCtrl = LocaleController(cfg.locale);
          addTearDown(() {
            c.sites.dispose();
            c.equipment.dispose();
            c.tonight.dispose();
            localeCtrl.dispose();
          });

          for (final Widget page in <Widget>[
            LocationsPage(now: _fixedNow),
            const SiteEditorPage(),
            const EquipmentPage(),
            const SetupWizardPage(),
            const DisplayPage(),
            const TutorialsPage(contentReader: _diskReader),
          ]) {
            await tester.pumpWidget(
              StarNoteApp(
                key: UniqueKey(),
                localeController: localeCtrl,
                siteController: c.sites,
                equipmentController: c.equipment,
                contentReader: _diskReader,
                home: page,
              ),
            );
            await tester.pumpAndSettle();
          }
        },
      );

      testWidgets('P2 AppShell, SolarPage (notice & main) and SpectrumPage at '
          '${cfg.label}', (WidgetTester tester) async {
        tester.view.physicalSize = cfg.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ({
          SiteController sites,
          EquipmentController equipment,
          TonightController tonight,
        })
        c = await _buildControllers();
        final LocaleController localeCtrl = LocaleController(cfg.locale);
        final SolarController solarNotice = SolarController(
          safetyStore: MemorySolarSafetyStore(),
          activityService: SolarActivityService(
            get: (Uri _, Map<String, String> _) async =>
                (status: 200, body: '[]'),
          ),
          imageryService: SolarImageryService(
            getBytes: (Uri _, Map<String, String> _) async =>
                (status: 503, bytes: Uint8List(0)),
          ),
          clock: () => _fixedNow,
        );
        final SolarController solarReady = SolarController(
          safetyStore: MemorySolarSafetyStore(
            SolarSafetyRecord.confirm(_fixedNow),
          ),
          activityService: SolarActivityService(
            get: (Uri _, Map<String, String> _) async =>
                (status: 200, body: '[]'),
          ),
          imageryService: SolarImageryService(
            getBytes: (Uri _, Map<String, String> _) async =>
                (status: 503, bytes: Uint8List(0)),
          ),
          clock: () => _fixedNow,
        );
        final SpectrumController spectrum = SpectrumController(
          clock: () => _fixedNow,
          useIsolate: false,
        );
        addTearDown(() {
          c.sites.dispose();
          c.equipment.dispose();
          c.tonight.dispose();
          localeCtrl.dispose();
          solarNotice.dispose();
          solarReady.dispose();
          spectrum.dispose();
        });

        // AppShell (Night)
        await tester.pumpWidget(
          StarNoteApp(
            key: UniqueKey(),
            localeController: localeCtrl,
            siteController: c.sites,
            equipmentController: c.equipment,
            solarController: solarNotice,
            spectrumController: spectrum,
            contentReader: _diskReader,
            home: AppShell(
              tonightController: c.tonight,
              contentReader: _diskReader,
              now: _fixedNow,
              liveNow: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // SolarPage (mandatory notice)
        await tester.pumpWidget(
          StarNoteApp(
            key: UniqueKey(),
            localeController: localeCtrl,
            siteController: c.sites,
            equipmentController: c.equipment,
            solarController: solarNotice,
            contentReader: _diskReader,
            home: SolarPage(now: _fixedNow),
          ),
        );
        await tester.pumpAndSettle();

        // SolarPage (acknowledged main body)
        await tester.pumpWidget(
          StarNoteApp(
            key: UniqueKey(),
            localeController: localeCtrl,
            siteController: c.sites,
            equipmentController: c.equipment,
            solarController: solarReady,
            contentReader: _diskReader,
            home: SolarPage(now: _fixedNow),
          ),
        );
        await tester.pumpAndSettle();

        // SpectrumPage
        await tester.pumpWidget(
          StarNoteApp(
            key: UniqueKey(),
            localeController: localeCtrl,
            siteController: c.sites,
            equipmentController: c.equipment,
            spectrumController: spectrum,
            contentReader: _diskReader,
            home: SpectrumPage(now: _fixedNow, liveNow: false),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets(
        'P4 AiSettings, AiGuide, Recommendations, HorizonEditor, SkyPointer '
        'and HorizonScanner at ${cfg.label}',
        (WidgetTester tester) async {
          tester.view.physicalSize = cfg.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final ({
            SiteController sites,
            EquipmentController equipment,
            TonightController tonight,
          })
          c = await _buildControllers();
          final TonightPlan plan = _buildSamplePlan(c.sites, c.equipment);
          final LocaleController localeCtrl = LocaleController(cfg.locale);
          addTearDown(() {
            c.sites.dispose();
            c.equipment.dispose();
            c.tonight.dispose();
            localeCtrl.dispose();
          });

          for (final Widget page in <Widget>[
            const AiSettingsPage(),
            FirebaseSettingsPage(
              store: UserFirebaseConfigStore(MemorySecureStorage()),
            ),
            AiGuidePage(plan: plan, contentReader: _diskReader),
            RecommendationsPage(plan: plan),
            HorizonEditorPage(
              initialProfile: _sampleHorizon(),
              siteName: _hehuanshan.name,
              latitudeDeg: _hehuanshan.latitudeDeg,
              longitudeDeg: _hehuanshan.longitudeDeg,
              elevationM: _hehuanshan.elevationM,
              sensor: const UnsupportedOrientationSensor(),
            ),
            SkyPointerPage(
              target: plan.targets.first,
              plan: plan,
              sensor: const UnsupportedOrientationSensor(),
              now: _fixedNow,
              liveClock: false,
            ),
            HorizonScannerPage(
              initialProfile: _sampleHorizon(),
              siteName: _hehuanshan.name,
              latitudeDeg: _hehuanshan.latitudeDeg,
              longitudeDeg: _hehuanshan.longitudeDeg,
              elevationM: _hehuanshan.elevationM,
              sensor: const UnsupportedOrientationSensor(),
            ),
          ]) {
            await tester.pumpWidget(
              StarNoteApp(
                key: UniqueKey(),
                localeController: localeCtrl,
                siteController: c.sites,
                equipmentController: c.equipment,
                contentReader: _diskReader,
                home: page,
              ),
            );
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('DESIGN.md red-light pixel purity across P1, P2, P3 & P4 screens', () {
    testWidgets(
      'AppShell, Tonight, Solar, Spectrum, Tutorials, Display, Locations, '
      'Equipment, SetupWizard, Journal, JournalAchievements, Privacy, '
      'ReminderCenter, AiSettings, AiGuide, Recommendations, HorizonEditor, '
      'SkyPointer and HorizonScanner emit zero G/B',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(960, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ({
          SiteController sites,
          EquipmentController equipment,
          TonightController tonight,
        })
        c = await _buildControllers();
        final TonightPlan plan = _buildSamplePlan(c.sites, c.equipment);
        final AppearanceController appearance = AppearanceController(
          Appearance.red,
        );
        final LocaleController localeCtrl = LocaleController(
          const Locale('zh', 'TW'),
        );
        final SolarController solarReady = SolarController(
          safetyStore: MemorySolarSafetyStore(
            SolarSafetyRecord.confirm(_fixedNow),
          ),
          activityService: SolarActivityService(
            get: (Uri _, Map<String, String> _) async =>
                (status: 200, body: '[]'),
          ),
          imageryService: SolarImageryService(
            getBytes: (Uri _, Map<String, String> _) async =>
                (status: 503, bytes: Uint8List(0)),
          ),
          clock: () => _fixedNow,
        );
        final SpectrumController spectrum = SpectrumController(
          clock: () => _fixedNow,
          useIsolate: false,
        );
        addTearDown(() {
          c.sites.dispose();
          c.equipment.dispose();
          c.tonight.dispose();
          appearance.dispose();
          localeCtrl.dispose();
          solarReady.dispose();
          spectrum.dispose();
        });

        final List<({String name, Widget page})> pages =
            <({String name, Widget page})>[
              (
                name: 'AppShell',
                page: AppShell(
                  tonightController: c.tonight,
                  contentReader: _diskReader,
                  now: _fixedNow,
                  liveNow: false,
                ),
              ),
              (
                name: 'TonightPage',
                page: TonightPage(
                  controller: c.tonight,
                  now: _fixedNow,
                  liveNow: false,
                ),
              ),
              (name: 'SolarPage', page: SolarPage(now: _fixedNow)),
              (
                name: 'SpectrumPage',
                page: SpectrumPage(now: _fixedNow, liveNow: false),
              ),
              (
                name: 'TutorialsPage',
                page: const TutorialsPage(contentReader: _diskReader),
              ),
              (name: 'DisplayPage', page: const DisplayPage()),
              (name: 'AboutPage', page: const AboutPage()),
              (name: 'LocationsPage', page: LocationsPage(now: _fixedNow)),
              (name: 'EquipmentPage', page: const EquipmentPage()),
              (name: 'SetupWizardPage', page: const SetupWizardPage()),
              (name: 'JournalPage', page: const JournalPage()),
              (
                name: 'JournalAchievementsPage',
                page: const JournalAchievementsPage(),
              ),
              (name: 'PrivacyPage', page: const PrivacyPage()),
              (
                name: 'ReminderCenterPage',
                page: ReminderCenterPage(now: _fixedNow),
              ),
              (name: 'AiSettingsPage', page: const AiSettingsPage()),
              (
                name: 'FirebaseSettingsPage',
                page: FirebaseSettingsPage(
                  store: UserFirebaseConfigStore(MemorySecureStorage()),
                ),
              ),
              (
                name: 'AiGuidePage',
                page: AiGuidePage(plan: plan, contentReader: _diskReader),
              ),
              (
                name: 'RecommendationsPage',
                page: RecommendationsPage(plan: plan),
              ),
              (
                name: 'HorizonEditorPage',
                page: HorizonEditorPage(
                  initialProfile: _sampleHorizon(),
                  siteName: _hehuanshan.name,
                  latitudeDeg: _hehuanshan.latitudeDeg,
                  longitudeDeg: _hehuanshan.longitudeDeg,
                  elevationM: _hehuanshan.elevationM,
                  sensor: const UnsupportedOrientationSensor(),
                ),
              ),
              (
                name: 'SkyPointerPage',
                page: SkyPointerPage(
                  target: plan.targets.first,
                  plan: plan,
                  sensor: const UnsupportedOrientationSensor(),
                  now: _fixedNow,
                  liveClock: false,
                ),
              ),
              (
                name: 'HorizonScannerPage',
                page: HorizonScannerPage(
                  initialProfile: _sampleHorizon(),
                  siteName: _hehuanshan.name,
                  latitudeDeg: _hehuanshan.latitudeDeg,
                  longitudeDeg: _hehuanshan.longitudeDeg,
                  elevationM: _hehuanshan.elevationM,
                  sensor: const UnsupportedOrientationSensor(),
                ),
              ),
            ];

        for (final ({String name, Widget page}) entry in pages) {
          final GlobalKey key = GlobalKey();
          await tester.pumpWidget(
            RepaintBoundary(
              key: key,
              child: StarNoteApp(
                key: UniqueKey(),
                appearanceController: appearance,
                localeController: localeCtrl,
                siteController: c.sites,
                equipmentController: c.equipment,
                solarController: solarReady,
                spectrumController: spectrum,
                contentReader: _diskReader,
                home: entry.page,
              ),
            ),
          );
          await tester.pumpAndSettle();
          await _assertPureRedPixels(tester, key, screenName: entry.name);
        }
      },
    );
  });
}
