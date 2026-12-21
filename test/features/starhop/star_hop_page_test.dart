import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/starhop/starhop.dart';
import 'package:star_note/features/starhop/star_hop_canvas.dart';
import 'package:star_note/features/starhop/star_hop_page.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';
import 'package:star_note/ui/theme/app_theme.dart';
import 'package:star_note/ui/theme/palette.dart';

List<HopStar> _andromedaStars() => const <HopStar>[
  HopStar(
    id: 5447,
    raDeg: 17.433,
    decDeg: 35.621,
    mag: 2.07,
    name: 'Mirach',
    zhName: '奎宿九',
    bayer: 'Bet',
    constellation: 'And',
  ),
  HopStar(
    id: 4436,
    raDeg: 14.188,
    decDeg: 38.499,
    mag: 3.86,
    bayer: 'Mu',
    constellation: 'And',
  ),
  HopStar(
    id: 3881,
    raDeg: 12.454,
    decDeg: 41.079,
    mag: 4.53,
    bayer: 'Nu',
    constellation: 'And',
  ),
  HopStar(id: 9001, raDeg: 11.2, decDeg: 40.5, mag: 5.8),
  HopStar(id: 9002, raDeg: 15.6, decDeg: 37.1, mag: 5.4),
];

Widget _wrap({
  required Widget child,
  required Appearance appearance,
  Locale locale = const Locale('zh', 'TW'),
  double textScale = 1.0,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  locale: locale,
  theme: AppTheme.build(appearance),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (BuildContext context, Widget? home) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(textScale)),
    child: home!,
  ),
  home: child,
);

void main() {
  testWidgets('renders chart, switches finder FOV, toggles circles and legs', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrap(
        appearance: Appearance.night,
        locale: const Locale('en'),
        child: StarHopPage(
          targetLabel: 'M31 Andromeda Galaxy',
          targetRaDeg: 10.685,
          targetDecDeg: 41.269,
          starsLoader: () async => _andromedaStars(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('star-hop-canvas')),
      findsOneWidget,
    );
    expect(find.textContaining('Mirach'), findsWidgets);
    expect(
      find.byKey(const ValueKey<String>('star-hop-leg-0')),
      findsOneWidget,
    );

    // Toggle finder circles off and back on.
    final Finder circlesBtn = find.byKey(
      const ValueKey<String>('star-hop-toggle-circles'),
    );
    await tester.tap(circlesBtn);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<StarHopCanvas>(find.byType(StarHopCanvas))
          .showFinderCircles,
      isFalse,
    );
    await tester.tap(circlesBtn);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<StarHopCanvas>(find.byType(StarHopCanvas))
          .showFinderCircles,
      isTrue,
    );

    // Switch to 1.5° eyepiece FOV.
    await tester.tap(find.byKey(const ValueKey<String>('star-hop-fov-1.5')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<StarHopCanvas>(find.byType(StarHopCanvas))
          .route
          .finderFovDeg,
      1.5,
    );

    // Tap first leg to toggle highlight off.
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('star-hop-leg-0')),
    );
    await tester.tap(find.byKey(const ValueKey<String>('star-hop-leg-0')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<StarHopCanvas>(find.byType(StarHopCanvas)).selectedLegIndex,
      isNull,
    );
  });

  testWidgets('shows notice on load error and empty catalog', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(600, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrap(
        appearance: Appearance.night,
        locale: const Locale('en'),
        child: StarHopPage(
          key: const ValueKey<String>('error-case'),
          targetLabel: 'M31',
          targetRaDeg: 10.685,
          targetDecDeg: 41.269,
          starsLoader: () async => throw StateError('disk'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not load catalog stars'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        appearance: Appearance.night,
        locale: const Locale('en'),
        child: StarHopPage(
          key: const ValueKey<String>('empty-case'),
          targetLabel: 'M31',
          targetRaDeg: 10.685,
          targetDecDeg: 41.269,
          starsLoader: () async => const <HopStar>[],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Not enough catalog guide stars'),
      findsOneWidget,
    );
  });

  testWidgets(
    'shows low-anchor notice when site and referenceTime place stars below threshold',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final ObservingSite taipei = ObservingSite(
        id: 'taipei',
        name: 'Taipei',
        latitudeDeg: 25.033,
        longitudeDeg: 121.565,
        elevationM: 10,
        timeZoneId: 'Asia/Taipei',
      );
      const List<HopStar> farSouthStars = <HopStar>[
        HopStar(
          id: 7001,
          raDeg: 200.0,
          decDeg: -80.0,
          mag: 2.0,
          name: 'SouthPoleStar',
        ),
      ];

      await tester.pumpWidget(
        _wrap(
          appearance: Appearance.night,
          child: StarHopPage(
            targetLabel: '47 Tuc',
            targetRaDeg: 205.0,
            targetDecDeg: -78.0,
            site: taipei,
            referenceTime: DateTime.utc(2026, 12, 21, 14),
            starsLoader: () async => farSouthStars,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('star-hop-anchor-low-notice')),
        findsOneWidget,
      );
      expect(find.textContaining('沒有夠高的亮星'), findsOneWidget);
      expect(find.textContaining('位置角'), findsOneWidget);
      expect(find.textContaining('方向以天球座標為準'), findsOneWidget);
      expect(find.textContaining('方位角'), findsNothing);
    },
  );

  testWidgets(
    'shows altitude-specific relaxed notice when nearby bright stars are too low',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final ObservingSite taipei = ObservingSite(
        id: 'taipei',
        name: 'Taipei',
        latitudeDeg: 25.033,
        longitudeDeg: 121.565,
        elevationM: 10,
        timeZoneId: 'Asia/Taipei',
      );
      // At 2026-12-21 14:00 UTC (22:00 Taipei, LST ~60°):
      // Dec -62° culminates at ~3° (< 10°); Dec -46° culminates at ~19° (>= 10°).
      const List<HopStar> stars = <HopStar>[
        HopStar(
          id: 7101,
          raDeg: 60.0,
          decDeg: -62.0,
          mag: 1.5,
          name: 'LowBright',
        ),
        HopStar(
          id: 7102,
          raDeg: 60.0,
          decDeg: -46.0,
          mag: 4.2,
          name: 'HighFaint',
        ),
      ];

      await tester.pumpWidget(
        _wrap(
          appearance: Appearance.night,
          child: StarHopPage(
            targetLabel: 'SouthObj',
            targetRaDeg: 60.0,
            targetDecDeg: -54.0,
            site: taipei,
            referenceTime: DateTime.utc(2026, 12, 21, 14),
            starsLoader: () async => stars,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('star-hop-anchor-relaxed-notice')),
        findsOneWidget,
      );
      expect(find.textContaining('附近較亮的星這個時間都太低'), findsOneWidget);
      expect(find.textContaining('HighFaint'), findsWidgets);
      expect(find.textContaining('沒有 3.5 等以上的亮星'), findsNothing);
    },
  );

  for (final ({Size size, Locale locale, double scale}) cfg
      in <({Size size, Locale locale, double scale})>[
        (
          size: const Size(360, 800),
          locale: const Locale('zh', 'TW'),
          scale: 1.45,
        ),
        (size: const Size(360, 800), locale: const Locale('en'), scale: 1.45),
        (
          size: const Size(1440, 900),
          locale: const Locale('zh', 'TW'),
          scale: 1.0,
        ),
        (size: const Size(1440, 900), locale: const Locale('en'), scale: 1.0),
      ]) {
    testWidgets(
      'no overflow at ${cfg.size.width.toInt()}x${cfg.size.height.toInt()} ${cfg.locale} ${cfg.scale}x',
      (WidgetTester tester) async {
        tester.view.physicalSize = cfg.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _wrap(
            appearance: Appearance.night,
            locale: cfg.locale,
            textScale: cfg.scale,
            child: StarHopPage(
              targetLabel: 'M31 Andromeda Galaxy',
              targetRaDeg: 10.685,
              targetDecDeg: 41.269,
              starsLoader: () async => _andromedaStars(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('red-light mode renders zero green and blue pixels', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final GlobalKey boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: _wrap(
          appearance: Appearance.red,
          child: StarHopPage(
            targetLabel: 'M31',
            targetRaDeg: 10.685,
            targetDecDeg: 41.269,
            starsLoader: () async => _andromedaStars(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final RenderRepaintBoundary boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final ui.Image image = (await tester.runAsync(boundary.toImage))!;
    final bytes = (await tester.runAsync(image.toByteData))!;
    for (int i = 0; i < bytes.lengthInBytes; i += 4) {
      final int g = bytes.getUint8(i + 1);
      final int b = bytes.getUint8(i + 2);
      final int a = bytes.getUint8(i + 3);
      if (a > 0) {
        expect(g, 0, reason: 'non-zero green pixel at byte $i');
        expect(b, 0, reason: 'non-zero blue pixel at byte $i');
      }
    }
    image.dispose();
  });
}
