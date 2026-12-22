import 'dart:async' show unawaited;
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/solar/solar_activity.dart';
import 'package:star_note/core/solar/solar_safety.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/display_page.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/shell/app_shell.dart';
import 'package:star_note/features/solar/solar_controller.dart';
import 'package:star_note/features/spectrum/spectrum_controller.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

const ValueKey<String> _ring = ValueKey<String>('keyboard-focus-ring');

class _EmptyTonight implements TonightDataSource {
  @override
  Future<List<CatalogCandidate>> loadCandidates() async => <CatalogCandidate>[];

  @override
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  ) async => (brightness: SkyBrightness.fromBortle(3), covered: true);

  @override
  Future<void> dispose() async {}
}

/// Read from disk: the asset bundle's cache does not survive between tests.
Future<String> _diskReader(String path) =>
    Future<String>.value(File(path).readAsStringSync());

Future<void> _ctrl(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

Future<DisplayController> _pump(
  WidgetTester tester, {
  Widget? home,
  Size size = const Size(1280, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final DisplayController display = DisplayController();
  await tester.pumpWidget(
    StarNoteApp(
      localeController: LocaleController(const Locale('en')),
      displayController: display,
      contentReader: _diskReader,
      solarController: SolarController(
        safetyStore: MemorySolarSafetyStore(),
        activityService: SolarActivityService(
          get: (Uri _, Map<String, String> _) async =>
              (status: 200, body: '[]'),
        ),
        imageryService: SolarImageryService(
          getBytes: (Uri _, Map<String, String> _) async =>
              (status: 503, bytes: Uint8List(0)),
        ),
      ),
      spectrumController: SpectrumController(useIsolate: false),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
  return display;
}

NavigatorState _navigator(WidgetTester tester) =>
    tester.state<NavigatorState>(find.byType(Navigator).first);

/// Which section is on screen.
AppSection _section(WidgetTester tester) =>
    AppSection.values[tester
        .widget<IndexedStack>(find.byType(IndexedStack).first)
        .index!];

void main() {
  AppShell buildShell() => AppShell(
    initialSection: AppSection.tutorials,
    liveNow: false,
    contentReader: _diskReader,
    tonightController: TonightController(
      dataSource: _EmptyTonight(),
      useIsolate: false,
    ),
  );

  testWidgets('Ctrl+number switches section and Escape goes back', (
    WidgetTester tester,
  ) async {
    await _pump(tester, home: buildShell());
    expect(_section(tester), AppSection.tutorials);

    await _ctrl(tester, LogicalKeyboardKey.digit3);
    expect(_section(tester), AppSection.spectrum);
    await _ctrl(tester, LogicalKeyboardKey.digit2);
    expect(_section(tester), AppSection.solar);

    await _press(tester, LogicalKeyboardKey.escape);
    expect(_section(tester), AppSection.tonight);
  });

  testWidgets('Ctrl+R turns red light on and off', (WidgetTester tester) async {
    final DisplayController display = await _pump(tester, home: buildShell());
    await _ctrl(tester, LogicalKeyboardKey.keyR);
    expect(display.value.appearance, Appearance.red);
    await _ctrl(tester, LogicalKeyboardKey.keyR);
    expect(display.value.appearance, Appearance.night);
  });

  testWidgets('Escape leaves a sub-page and closes a dialog', (
    WidgetTester tester,
  ) async {
    await _pump(tester, home: buildShell());
    unawaited(
      _navigator(tester)
          .push(MaterialPageRoute<void>(builder: (_) => const DisplayPage())),
    );
    await tester.pumpAndSettle();

    // Section keys would drop the sub-page, so they wait for the main screen.
    await _ctrl(tester, LogicalKeyboardKey.digit1);
    expect(find.byType(DisplayPage), findsOneWidget);

    unawaited(
      showDialog<void>(
        context: tester.element(find.byType(DisplayPage)),
        builder: (_) => const AlertDialog(content: Text('dialog')),
      ),
    );
    await tester.pumpAndSettle();
    await _press(tester, LogicalKeyboardKey.escape);
    expect(find.text('dialog'), findsNothing);
    expect(find.byType(DisplayPage), findsOneWidget);

    await _press(tester, LogicalKeyboardKey.escape);
    expect(find.byType(DisplayPage), findsNothing);
  });

  testWidgets('a dialog that cannot be tapped away stays', (
    WidgetTester tester,
  ) async {
    await _pump(tester, home: buildShell());
    unawaited(
      showDialog<void>(
        context: tester.element(find.byType(AppShell)),
        barrierDismissible: false,
        builder: (_) => const AlertDialog(content: Text('must answer')),
      ),
    );
    await tester.pumpAndSettle();
    await _press(tester, LogicalKeyboardKey.escape);
    expect(find.text('must answer'), findsOneWidget);
  });

  testWidgets('shortcuts wait while typing; Escape first leaves the field', (
    WidgetTester tester,
  ) async {
    final DisplayController display = await _pump(tester, home: buildShell());
    unawaited(
      _navigator(tester).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(
            body: TextField(key: ValueKey<String>('field'), autofocus: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await _ctrl(tester, LogicalKeyboardKey.keyR);
    expect(display.value.appearance, Appearance.night);

    await _press(tester, LogicalKeyboardKey.escape);
    expect(find.byKey(const ValueKey<String>('field')), findsOneWidget);
    await _press(tester, LogicalKeyboardKey.escape);
    expect(find.byKey(const ValueKey<String>('field')), findsNothing);
  });

  testWidgets('Tab walks the rail first, marked in all three appearances', (
    WidgetTester tester,
  ) async {
    final DisplayController display = await _pump(tester, home: buildShell());
    expect(find.byKey(_ring), findsNothing);

    for (final Appearance appearance in Appearance.values) {
      await display.setAppearance(appearance);
      await tester.pumpAndSettle();
      await _press(tester, LogicalKeyboardKey.tab);
      expect(find.byKey(_ring), findsOneWidget, reason: appearance.name);
      final BoxDecoration decoration =
          tester.widget<DecoratedBox>(find.byKey(_ring)).decoration
              as BoxDecoration;
      expect(
        decoration.border!.top.color,
        Palette.of(appearance).text,
        reason: appearance.name,
      );
    }

    // The mouse or a finger takes the mark away again.
    await tester.tapAt(const Offset(1000, 890));
    await tester.pumpAndSettle();
    expect(find.byKey(_ring), findsNothing);
  });

  testWidgets('Tab reaches every main destination and Enter opens it', (
    WidgetTester tester,
  ) async {
    await _pump(tester, home: buildShell());
    final List<String> reached = <String>[];
    for (int i = 0; i < 40; i++) {
      await _press(tester, LogicalKeyboardKey.tab);
      final BuildContext focused = FocusManager.instance.primaryFocus!.context!;
      focused.visitAncestorElements((Element element) {
        final Key? key = element.widget.key;
        if (key is ValueKey<String> && key.value.startsWith('shell-')) {
          if (key.value != 'shell-rail') reached.add(key.value);
          return false;
        }
        return true;
      });
    }
    final List<String> order = reached.toSet().toList();
    expect(order.take(6), <String>[
      'shell-nav-tonight',
      'shell-nav-solar',
      'shell-nav-spectrum',
      'shell-nav-tutorials',
      'shell-rail-events',
      'shell-rail-journal',
    ]);
    expect(order, contains('shell-rail-display'));
    expect(order, contains('shell-rail-about'));

    // Round to the first section again and open it.
    while (true) {
      await _press(tester, LogicalKeyboardKey.tab);
      final BuildContext focused = FocusManager.instance.primaryFocus!.context!;
      if (focused.findAncestorWidgetOfExactType<InkWell>()?.key ==
          const ValueKey<String>('shell-nav-solar')) {
        break;
      }
    }
    await _press(tester, LogicalKeyboardKey.enter);
    expect(_section(tester), AppSection.solar);
  });

  testWidgets('the Display page lists the keys on Windows', (
    WidgetTester tester,
  ) async {
    await _pump(tester, home: const DisplayPage(), size: const Size(360, 800));
    expect(
      find.byKey(const ValueKey<String>('display-keyboard-help')),
      findsOneWidget,
    );
    expect(find.text('Ctrl+4'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('the Display page does not list keys on a phone', (
    WidgetTester tester,
  ) async {
    await _pump(tester, home: const DisplayPage(), size: const Size(360, 800));
    expect(
      find.byKey(const ValueKey<String>('display-keyboard-help')),
      findsNothing,
    );
  });
}
