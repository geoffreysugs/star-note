import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/sensors/screen_keep_awake.dart';
import 'package:star_note/core/store/preference_store.dart';
import 'package:star_note/features/settings/display_controller.dart';
import 'package:star_note/features/settings/display_page.dart';
import 'package:star_note/features/settings/screen_wake_controller.dart';
import 'package:star_note/ui/theme/palette.dart';

const ValueKey<String> _switchKey = ValueKey<String>(
  'display-keep-awake-switch',
);

/// Records what the app asks of the native screen channel.
List<bool> _recordScreenCalls(WidgetTester tester) {
  final List<bool> calls = <bool>[];
  ScreenKeepAwake.resetForTesting();
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    ScreenKeepAwake.channel,
    (MethodCall call) async {
      calls.add((call.arguments as Map<Object?, Object?>)['enabled']! as bool);
      return null;
    },
  );
  addTearDown(() {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      ScreenKeepAwake.channel,
      null,
    );
    ScreenKeepAwake.resetForTesting();
  });
  return calls;
}

Future<void> _lifecycle(WidgetTester tester, AppLifecycleState state) async {
  tester.binding.handleAppLifecycleStateChanged(state);
  await tester.pump();
}

void main() {
  test('the choice defaults to on and is remembered', () async {
    final MemoryPreferenceStore store = MemoryPreferenceStore();
    final ScreenWakeController first = ScreenWakeController(store: store);
    await first.load();
    expect(first.keepAwakeInRedMode, isTrue);
    await first.setKeepAwakeInRedMode(false);

    final ScreenWakeController second = ScreenWakeController(store: store);
    await second.load();
    expect(second.keepAwakeInRedMode, isFalse);
  });

  testWidgets('holds the screen only in red light and in the foreground', (
    WidgetTester tester,
  ) async {
    final List<bool> calls = _recordScreenCalls(tester);
    final DisplayController display = DisplayController();
    final ScreenWakeController wake = ScreenWakeController();
    await tester.pumpWidget(
      StarNoteApp(
        displayController: display,
        screenWakeController: wake,
        home: const DisplayPage(),
      ),
    );
    await tester.pumpAndSettle();
    expect(calls, isEmpty);

    await display.setAppearance(Appearance.red);
    await tester.pumpAndSettle();
    expect(calls, <bool>[true]);

    // A dialog or the notification shade does not count as leaving.
    await _lifecycle(tester, AppLifecycleState.inactive);
    expect(calls, <bool>[true]);
    await _lifecycle(tester, AppLifecycleState.hidden);
    await _lifecycle(tester, AppLifecycleState.paused);
    expect(calls, <bool>[true, false]);
    await _lifecycle(tester, AppLifecycleState.hidden);
    await _lifecycle(tester, AppLifecycleState.inactive);
    await _lifecycle(tester, AppLifecycleState.resumed);
    expect(calls, <bool>[true, false, true]);

    await tester.ensureVisible(find.byKey(_switchKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_switchKey));
    await tester.pumpAndSettle();
    expect(calls, <bool>[true, false, true, false]);
    expect(wake.keepAwakeInRedMode, isFalse);

    await tester.tap(find.byKey(_switchKey));
    await tester.pumpAndSettle();
    await display.setAppearance(Appearance.night);
    await tester.pumpAndSettle();
    expect(calls, <bool>[true, false, true, false, true, false]);
  });

  testWidgets('does nothing on Windows and shows no switch', (
    WidgetTester tester,
  ) async {
    final List<bool> calls = _recordScreenCalls(tester);
    final DisplayController display = DisplayController();
    await tester.pumpWidget(
      StarNoteApp(displayController: display, home: const DisplayPage()),
    );
    await display.setAppearance(Appearance.red);
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    expect(find.byKey(_switchKey), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
}
