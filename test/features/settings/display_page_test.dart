import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_presets.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/settings/display_store.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/equipment/equipment_page.dart';
import 'package:star_note/features/equipment/setup_wizard_page.dart';
import 'package:star_note/features/location/locations_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/display_page.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/tonight/target_detail_page.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tonight/tonight_page.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';
import 'package:star_note/ui/theme/app_theme.dart';
import 'package:star_note/ui/theme/palette.dart';
import 'package:star_note/ui/theme/red_light_filter.dart';

class _TestDataSource implements TonightDataSource {
  @override
  Future<List<CatalogCandidate>> loadCandidates() async => <CatalogCandidate>[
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
  ];

  @override
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  ) async => (brightness: SkyBrightness.fromBortle(3), covered: true);

  @override
  Future<void> dispose() async {}
}

class _FailingDisplayStore implements DisplayStore {
  _FailingDisplayStore({this.throwFormat = false});

  final bool throwFormat;
  int saves = 0;

  @override
  Future<DisplaySettings> load() async {
    if (throwFormat) {
      throw const FormatException('corrupt');
    }
    throw const FileSystemException('disk locked');
  }

  @override
  Future<void> save(DisplaySettings settings) async {
    saves++;
  }

  @override
  Future<String?> setAsideUnreadable() async => 'display.json.unreadable';
}

final ObservingSite _hehuanshan = ObservingSite(
  id: 'hehuan',
  name: '合歡山昆陽',
  latitudeDeg: 24.122,
  longitudeDeg: 121.273,
  elevationM: 3070,
  timeZoneId: 'Asia/Taipei',
);

final DateTime _fixedNow = DateTime.utc(2026, 12, 14, 13);

Future<
  ({
    SiteController sites,
    EquipmentController equipment,
    TonightController tonight,
  })
>
_buildControllers() async {
  final SiteController sites = SiteController(
    MemorySiteStore(
      SiteBook(sites: <ObservingSite>[_hehuanshan], selectedId: _hehuanshan.id),
    ),
  );
  await sites.load();

  final EquipmentProfile dob = EquipmentPresets.dobsonian150.toProfile(
    profileId: 'dob-150',
    name: '150 mm 杜布森反射鏡',
  );
  final EquipmentController equipment = EquipmentController(
    MemoryEquipmentStore(
      EquipmentBook(profiles: <EquipmentProfile>[dob], selectedId: dob.id),
    ),
  );
  await equipment.load();

  final TonightController tonight = TonightController(
    dataSource: _TestDataSource(),
    clock: () => _fixedNow,
    useIsolate: false,
  );
  return (sites: sites, equipment: equipment, tonight: tonight);
}

Future<void> _assertPureRedPixels(
  WidgetTester tester,
  GlobalKey boundaryKey, {
  required String label,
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
  expect(rgba, isNotNull, reason: '$label failed to capture');
  final Uint8List bytes = rgba!.buffer.asUint8List();
  int redPixels = 0;
  for (int i = 0; i < bytes.length; i += 4) {
    final int r = bytes[i];
    final int g = bytes[i + 1];
    final int b = bytes[i + 2];
    expect(g, 0, reason: '$label pixel ${i ~/ 4} has green=$g');
    expect(b, 0, reason: '$label pixel ${i ~/ 4} has blue=$b');
    if (r > 0) {
      redPixels++;
    }
  }
  expect(redPixels, greaterThan(0), reason: '$label rendered all black');
}

void main() {
  group('DisplayController', () {
    test('loads, mutates, and persists settings through store', () async {
      final MemoryDisplayStore store = MemoryDisplayStore(
        const DisplaySettings(
          appearance: Appearance.day,
          redBrightness: 0.5,
          textSize: TextSizeMode.large,
        ),
      );
      final DisplayController ctrl = DisplayController(store);
      addTearDown(ctrl.dispose);

      await ctrl.load();
      expect(ctrl.loaded, isTrue);
      expect(ctrl.value.appearance, Appearance.day);
      expect(ctrl.value.redBrightness, 0.5);
      expect(ctrl.value.textSize, TextSizeMode.large);

      await ctrl.toggleRedLight();
      expect(ctrl.value.appearance, Appearance.red);
      expect(ctrl.value.lastNonRedAppearance, Appearance.day);
      expect(store.saves, 1);

      await ctrl.setRedBrightness(0.4);
      expect(ctrl.value.redBrightness, 0.4);
      expect(store.saves, 2);

      await ctrl.setTextSize(TextSizeMode.extraLarge);
      expect(ctrl.value.textSize, TextSizeMode.extraLarge);
      expect(store.saves, 3);
    });

    test('sets aside corrupt store on FormatException and preserves locked store on I/O error', () async {
      final _FailingDisplayStore corrupt = _FailingDisplayStore(
        throwFormat: true,
      );
      final DisplayController ctrlCorrupt = DisplayController(corrupt);
      addTearDown(ctrlCorrupt.dispose);
      await ctrlCorrupt.load();
      expect(ctrlCorrupt.setAsidePath, 'display.json.unreadable');
      expect(ctrlCorrupt.readFailed, isFalse);
      expect(ctrlCorrupt.value, const DisplaySettings());

      final _FailingDisplayStore locked = _FailingDisplayStore();
      final DisplayController ctrlLocked = DisplayController(locked);
      addTearDown(ctrlLocked.dispose);
      await ctrlLocked.load();
      expect(ctrlLocked.readFailed, isTrue);
      await ctrlLocked.setAppearance(Appearance.red);
      expect(locked.saves, 0);
    });
  });

  group('DisplayPage and TonightPage quick red-light toggle', () {
    testWidgets(
      'switching appearance, red brightness, and text size updates app live',
      (WidgetTester tester) async {
        final DisplayController display = DisplayController(
          MemoryDisplayStore(),
        );
        final LocaleController locale = LocaleController(
          const Locale('zh', 'TW'),
        );
        addTearDown(() {
          display.dispose();
          locale.dispose();
        });

        await tester.pumpWidget(
          StarNoteApp(
            displayController: display,
            localeController: locale,
            home: const DisplayPage(),
          ),
        );
        await tester.pumpAndSettle();

        // Red brightness panel is hidden in night mode.
        expect(
          find.byKey(const ValueKey<String>('display-red-brightness-panel')),
          findsNothing,
        );

        // Switch to red-light mode.
        await tester.tap(
          find.byKey(const ValueKey<String>('display-appearance-red')),
        );
        await tester.pumpAndSettle();
        expect(display.value.appearance, Appearance.red);
        expect(
          find.byKey(const ValueKey<String>('display-red-brightness-panel')),
          findsOneWidget,
        );
        expect(find.text('100%'), findsWidgets);

        // Tap Dark site (40%) preset.
        await tester.tap(
          find.byKey(const ValueKey<String>('display-red-preset-dark')),
        );
        await tester.pumpAndSettle();
        expect(display.value.redBrightness, 0.4);
        final StarNoteTheme sn = StarNoteTheme.of(
          tester.element(find.byType(DisplayPage)),
        );
        expect(sn.redBrightness, 0.4);
        expect(sn.palette.text.r, Palette.redScaled(0.4).text.r);

        // Switch to Large text (125%) and verify MediaQuery.textScaler updates.
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<String>('display-textsize-large')),
          200,
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('display-textsize-large')),
        );
        await tester.pumpAndSettle();
        expect(display.value.textSize, TextSizeMode.large);
        final MediaQueryData mq = MediaQuery.of(
          tester.element(find.byType(DisplayPage)),
        );
        expect(mq.textScaler.scale(14), closeTo(14 * 1.25, 1e-6));
      },
    );

    testWidgets(
      'TonightPage AppBar red-light button toggles red-light and restores previous mode',
      (WidgetTester tester) async {
        final ({
          SiteController sites,
          EquipmentController equipment,
          TonightController tonight,
        })
        c = await _buildControllers();
        final DisplayController display = DisplayController(
          MemoryDisplayStore(),
          const DisplaySettings(appearance: Appearance.day),
        );
        addTearDown(() {
          c.sites.dispose();
          c.equipment.dispose();
          c.tonight.dispose();
          display.dispose();
        });

        await tester.pumpWidget(
          StarNoteApp(
            displayController: display,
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

        final Finder toggle = find.byKey(
          const ValueKey<String>('tonight-redlight-toggle'),
        );
        expect(toggle, findsOneWidget);

        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect(display.value.appearance, Appearance.red);

        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect(display.value.appearance, Appearance.day);
      },
    );

    testWidgets(
      'DisplayPage shows readFailed banner on FileSystemException and skips saving',
      (WidgetTester tester) async {
        final _FailingDisplayStore store = _FailingDisplayStore();
        final DisplayController display = DisplayController(store);
        final LocaleController locale = LocaleController(
          const Locale('zh', 'TW'),
        );
        addTearDown(() {
          display.dispose();
          locale.dispose();
        });

        await display.load();
        expect(display.readFailed, isTrue);

        await tester.pumpWidget(
          StarNoteApp(
            displayController: display,
            localeController: locale,
            home: const DisplayPage(),
          ),
        );
        await tester.pumpAndSettle();

        final AppLocalizations l10n = AppLocalizations.of(
          tester.element(find.byType(DisplayPage)),
        );
        expect(find.text(l10n.displayReadFailed), findsOneWidget);
        expect(find.text(l10n.displaySaveFailed), findsNothing);
        expect(find.text(l10n.displaySessionOnly), findsNothing);

        await tester.tap(
          find.byKey(const ValueKey<String>('display-appearance-red')),
        );
        await tester.pumpAndSettle();
        await display.flush();

        expect(display.value.appearance, Appearance.red);
        expect(store.saves, 0);
        expect(find.text(l10n.displayReadFailed), findsOneWidget);
      },
    );

    testWidgets('DisplayPage localizes preview figures for zh_TW and en', (
      WidgetTester tester,
    ) async {
      final DisplayController display = DisplayController(MemoryDisplayStore());
      final LocaleController locale = LocaleController(
        const Locale('zh', 'TW'),
      );
      addTearDown(() {
        display.dispose();
        locale.dispose();
      });

      await tester.pumpWidget(
        StarNoteApp(
          displayController: display,
          localeController: locale,
          home: const DisplayPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('22:40 · 61° · 4.0 等'), findsOneWidget);
      expect(find.text('22:40 · 61° · mag 4.0'), findsNothing);

      await locale.select(const Locale('en'));
      await tester.pumpAndSettle();

      expect(find.text('22:40 · 61° · mag 4.0'), findsOneWidget);
      expect(find.text('22:40 · 61° · 4.0 等'), findsNothing);
    });
  });

  group('Red-light pixel purity (dimmed palette & RedLightFilter)', () {
    testWidgets(
      'DisplayPage at 100% and 40% red brightness emits zero G/B pixels',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(960, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        for (final double brightness in <double>[1.0, 0.40]) {
          final DisplayController display = DisplayController(
            MemoryDisplayStore(),
            DisplaySettings(
              appearance: Appearance.red,
              redBrightness: brightness,
            ),
          );
          final GlobalKey key = GlobalKey();
          await tester.pumpWidget(
            RepaintBoundary(
              key: key,
              child: StarNoteApp(
                displayController: display,
                home: const DisplayPage(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await _assertPureRedPixels(
            tester,
            key,
            label: 'DisplayPage red=$brightness',
          );
          display.dispose();
        }
      },
    );

    testWidgets(
      'RedLightFilter converts colorful content to pure red with zero G/B',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(300, 300);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final DisplayController display = DisplayController(
          MemoryDisplayStore(),
          const DisplaySettings(appearance: Appearance.red, redBrightness: 0.5),
        );
        addTearDown(display.dispose);

        final GlobalKey key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: StarNoteApp(
              displayController: display,
              home: const Scaffold(
                body: Center(
                  child: RedLightFilter(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        SizedBox(
                          width: 60,
                          height: 60,
                          child: ColoredBox(color: Color(0xFF00FF00)),
                        ),
                        SizedBox(
                          width: 60,
                          height: 60,
                          child: ColoredBox(color: Color(0xFF0066FF)),
                        ),
                        SizedBox(
                          width: 60,
                          height: 60,
                          child: ColoredBox(color: Color(0xFFFFFFFF)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await _assertPureRedPixels(tester, key, label: 'RedLightFilter');
      },
    );
  });

  group(
    'Large-text observing mode layout safety (360dp phone & 1440px Windows)',
    () {
      for (final ({
            String label,
            Size size,
            Locale locale,
            TextSizeMode textSize,
          })
          cfg
          in <
            ({String label, Size size, Locale locale, TextSizeMode textSize})
          >[
            (
              label: 'phone-360-zh-large',
              size: const Size(360, 800),
              locale: const Locale('zh', 'TW'),
              textSize: TextSizeMode.large,
            ),
            (
              label: 'phone-360-en-extralarge',
              size: const Size(360, 800),
              locale: const Locale('en'),
              textSize: TextSizeMode.extraLarge,
            ),
            (
              label: 'desktop-1440-zh-extralarge',
              size: const Size(1440, 900),
              locale: const Locale('zh', 'TW'),
              textSize: TextSizeMode.extraLarge,
            ),
          ]) {
        testWidgets('core screens render without overflow at ${cfg.label}', (
          WidgetTester tester,
        ) async {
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
          final DisplayController display = DisplayController(
            MemoryDisplayStore(),
            DisplaySettings(
              appearance: Appearance.red,
              redBrightness: 0.7,
              textSize: cfg.textSize,
            ),
          );
          final LocaleController locale = LocaleController(cfg.locale);
          addTearDown(() {
            c.sites.dispose();
            c.equipment.dispose();
            c.tonight.dispose();
            display.dispose();
            locale.dispose();
          });

          for (final Widget page in <Widget>[
            const DisplayPage(),
            TonightPage(controller: c.tonight, now: _fixedNow, liveNow: false),
            LocationsPage(now: _fixedNow),
            const EquipmentPage(),
            const SetupWizardPage(),
          ]) {
            await tester.pumpWidget(
              StarNoteApp(
                displayController: display,
                localeController: locale,
                siteController: c.sites,
                equipmentController: c.equipment,
                home: page,
              ),
            );
            await tester.pumpAndSettle();
          }

          // Also open TargetDetailPage from TonightPage at large text.
          await tester.pumpWidget(
            StarNoteApp(
              displayController: display,
              localeController: locale,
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
          final Finder m42 = find.byKey(
            const ValueKey<String>('tonight-target-NGC1976'),
          );
          await tester.scrollUntilVisible(
            m42,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(m42);
          await tester.pumpAndSettle();
          expect(find.byType(TargetDetailPage), findsOneWidget);
        });
      }
    },
  );
}
