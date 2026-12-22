import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/settings/display_settings.dart';
import 'package:star_note/core/settings/display_store.dart';
import 'package:star_note/core/update/app_version.dart';
import 'package:star_note/core/update/external_link.dart';
import 'package:star_note/features/settings/about_page.dart';
import 'package:star_note/features/settings/credits.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/shell/app_shell.dart';
import 'package:star_note/ui/theme/palette.dart';

final List<String> _attributions = <String>[
  File('assets/data/ATTRIBUTION.md').readAsStringSync(),
  File('assets/geo/ATTRIBUTION.md').readAsStringSync(),
];

Iterable<String> _urlsIn(String markdown) =>
    RegExp(r'https?://[A-Za-z0-9._~/?=&%:#-]+')
        .allMatches(markdown)
        .map((Match m) => m[0]!);

/// First words of each entry in a table's "Source" column.
Iterable<String> _tableSources(String markdown) sync* {
  int? column;
  for (final String line in markdown.split('\n')) {
    if (!line.startsWith('|')) {
      column = null;
      continue;
    }
    final List<String> cells = line
        .split('|')
        .map((String c) => c.trim())
        .toList();
    if (column == null) {
      column = cells.indexWhere((String c) => c.contains('Source'));
    } else if (!line.startsWith('|---') && column >= 0) {
      yield cells[column].split(RegExp('[—,(]')).first.trim();
    }
  }
}

void main() {
  Future<List<Uri>> pump(
    WidgetTester tester, {
    Locale? locale,
    bool opens = true,
  }) async {
    final List<Uri> opened = <Uri>[];
    await tester.pumpWidget(
      StarNoteApp(
        home: AboutPage(
          linkOpener: ExternalLinkOpener(
            customLauncher: (Uri u) async {
              opened.add(u);
              return opens;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return opened;
  }

  /// Everything written on the page, as one string.
  String pageText(WidgetTester tester) => tester
      .widgetList<Text>(find.byType(Text))
      .map((Text t) => t.data ?? '')
      .join('\n');

  testWidgets('credits every source named in the ATTRIBUTION files', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    final String shown = pageText(tester);

    final Set<String> names = <String>{
      for (final String md in _attributions) ..._tableSources(md),
    };
    expect(names, contains('OpenNGC'));
    expect(names.length, greaterThanOrEqualTo(6));
    for (final String name in names) {
      expect(shown, contains(name), reason: '$name is not on the About page');
    }

    // Sources named in prose rather than in a table.
    final String all = _attributions.join('\n');
    for (final String name in <String>[
      'Stellarium',
      'Bright Star Catalogue',
      'VizieR',
      'timezone-boundary-builder',
      'OpenStreetMap',
      'IANA',
    ]) {
      expect(all, contains(name));
      expect(shown, contains(name), reason: '$name is not on the About page');
    }

    // And every link either file gives.
    for (final String md in _attributions) {
      for (final String url in _urlsIn(md)) {
        expect(shown, contains(url), reason: '$url is not on the About page');
      }
    }
  });

  test('every link is https, so the opener accepts it', () {
    for (final Credit c in kCredits) {
      for (final String url in <String>[...c.urls, ?c.licenceUrl]) {
        expect(Uri.parse(url).scheme, 'https', reason: '${c.name}: $url');
      }
    }
  });

  testWidgets('shows the version and opens links', (WidgetTester tester) async {
    final List<Uri> opened = await pump(tester);
    expect(
      find.text('Version ${AppVersion.current.displayString}'),
      findsOneWidget,
    );
    final Finder link = find.byKey(
      const ValueKey<String>(
        'credit-link-https://github.com/mattiaverga/OpenNGC',
      ),
    );
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pump();
    expect(opened, <Uri>[Uri.parse('https://github.com/mattiaverga/OpenNGC')]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a link that cannot be opened is shown instead', (
    WidgetTester tester,
  ) async {
    await pump(tester, opens: false);
    final Finder link = find.byKey(
      const ValueKey<String>('credit-link-https://celestrak.org/'),
    );
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(
      find.text('Could not open the browser. Go to https://celestrak.org/'),
      findsOneWidget,
    );
  });

  testWidgets('bundled licence texts are readable and listed', (
    WidgetTester tester,
  ) async {
    final List<LicenseEntry> entries = (await tester.runAsync(
      () => bundledLicences().toList(),
    ))!;
    expect(<String>[
      for (final LicenseEntry e in entries) ...e.packages,
    ], kBundledLicenceAssets.keys.toList());
    for (final LicenseEntry e in entries) {
      expect(e.paragraphs, isNotEmpty);
    }

    await pump(tester);
    await tester.tap(
      find.byKey(const ValueKey<String>('aboutPackageLicences')),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LicensePage), findsOneWidget);
  });

  for (final (Size size, String key) in <(Size, String)>[
    (const Size(360, 800), 'shell-menu-about'),
    (const Size(1440, 900), 'shell-rail-about'),
  ]) {
    testWidgets('reachable from the shell ($key)', (WidgetTester tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        StarNoteApp(
          home: const Scaffold(body: AppShellUtilityMenu()),
          contentReader: (String path) async => '',
        ),
      );
      if (key.startsWith('shell-rail')) {
        await tester.pumpWidget(
          StarNoteApp(
            key: UniqueKey(),
            home: const AppShell(initialSection: AppSection.tutorials),
            contentReader: (String path) async => File(path).readAsStringSync(),
          ),
        );
      }
      await tester.pumpAndSettle();
      if (key.startsWith('shell-menu')) {
        await tester.tap(
          find.byKey(const ValueKey<String>('shell-utility-menu')),
        );
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.byKey(ValueKey<String>(key)));
      await tester.tap(find.byKey(ValueKey<String>(key)));
      await tester.pumpAndSettle();
      expect(find.byType(AboutPage), findsOneWidget);
    });
  }

  testWidgets('licence page in red light at 360dp, 145% text', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const DisplaySettings settings = DisplaySettings(
      appearance: Appearance.red,
      textSize: TextSizeMode.extraLarge,
    );
    final DisplayController display = DisplayController(
      MemoryDisplayStore(settings),
      settings,
    );
    addTearDown(display.dispose);
    final GlobalKey boundary = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: StarNoteApp(displayController: display, home: const AboutPage()),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> expectOnlyRed() async {
      final RenderRepaintBoundary render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ByteData rgba = (await tester.runAsync<ByteData?>(() async {
        final ui.Image image = await render.toImage();
        final ByteData? data = await image.toByteData();
        image.dispose();
        return data;
      }))!;
      for (int i = 0; i < rgba.lengthInBytes; i += 4) {
        if (rgba.getUint8(i + 1) != 0 || rgba.getUint8(i + 2) != 0) {
          fail('green or blue at pixel ${i ~/ 4}');
        }
      }
    }

    await expectOnlyRed();
    await tester.tap(
      find.byKey(const ValueKey<String>('aboutPackageLicences')),
    );
    for (int i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(LicensePage), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectOnlyRed();
  });
}
