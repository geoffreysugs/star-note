// The journal editor's AI tidy-up, against a fake transport: nothing here
// reaches the network.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/core/ai/ai.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/journal/journal.dart';
import 'package:star_note/core/secure/secure.dart';
import 'package:star_note/features/ai/ai_controller.dart';
import 'package:star_note/features/ai/ai_settings_page.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/journal/journal_controller.dart';
import 'package:star_note/features/journal/journal_editor_page.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';
import 'package:star_note/ui/theme/app_theme.dart';
import 'package:star_note/ui/theme/palette.dart';

import '../journal/journal_fixtures.dart';

const String _note = 'm42 很亮,四合星看得到3顆';
const String _tidied = 'M42 很亮，四合星看得到 3 顆。';

class _Transport implements ClaudeHttpTransport {
  final List<String> bodies = <String>[];
  int status = 200;
  String stopReason = 'end_turn';
  String reply = _tidied;

  @override
  Future<ClaudeHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
  }) async {
    bodies.add(body);
    return ClaudeHttpResponse(
      statusCode: status,
      headers: const <String, String>{},
      body: status != 200
          ? '{"error":{"type":"overloaded_error","message":"busy"}}'
          : jsonEncode(<String, Object?>{
              'id': 'msg_1',
              'model': ClaudeModels.defaultModel,
              'stop_reason': stopReason,
              'content': <Object?>[
                <String, Object?>{'type': 'text', 'text': reply},
              ],
            }),
    );
  }

  @override
  Future<ClaudeHttpStreamResponse> postStream({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
  }) => throw UnimplementedError();
}

Future<JournalController> _pump(
  WidgetTester tester, {
  required _Transport transport,
  bool withKey = true,
  Appearance appearance = Appearance.night,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final MemorySecureStorage storage = MemorySecureStorage();
  if (withKey) {
    await storage.write(SecureStorageKeys.claudeApiKey, 'sk-ant-test-value');
  }
  final AiController ai = AiController(
    secureStorage: storage,
    transport: transport,
  );
  await ai.load();
  final JournalController journal = JournalController(
    store: MemoryJournalStore(<JournalEntry>[
      journalEntry(id: 'e1', notes: _note, seeing: 4),
    ]),
  );
  await journal.load();
  final EquipmentController equipment = EquipmentController(
    MemoryEquipmentStore(),
  );
  await equipment.load();

  await tester.pumpWidget(
    AiScope(
      controller: ai,
      child: JournalScope(
        controller: journal,
        child: EquipmentScope(
          equipment: equipment,
          child: MaterialApp(
            theme: AppTheme.build(appearance),
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (BuildContext context, Widget? child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.45)),
              child: child!,
            ),
            home: const JournalEditorPage(entryId: 'e1'),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return journal;
}

Finder _key(String k) => find.byKey(ValueKey<String>(k));

Future<void> _tap(WidgetTester tester, String key) async {
  if (_key(key).evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      _key(key),
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(_key(key));
  await tester.pumpAndSettle();
  await tester.tap(_key(key));
  await tester.pumpAndSettle();
}

Future<String> _notesText(WidgetTester tester) async {
  if (_key('journal-notes-field').evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      _key('journal-notes-field'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  return tester.widget<TextField>(_key('journal-notes-field')).controller!.text;
}

void main() {
  testWidgets('shows what is sent first and replaces only when accepted', (
    WidgetTester tester,
  ) async {
    final _Transport transport = _Transport();
    final JournalController journal = await _pump(tester, transport: transport);

    await _tap(tester, 'journal-tidy');
    expect(transport.bodies, isEmpty, reason: 'nothing before agreement');
    expect(_key('journal-tidy-payload'), findsOneWidget);
    await _tap(tester, 'journal-tidy-send');

    final String sent = transport.bodies.single;
    expect(sent, contains(_note));
    expect(sent, contains('Seeing rating: 4 of 5'));
    expect(sent, isNot(contains('合歡山')));
    expect(sent, isNot(contains('24.12')));
    expect(sent, isNot(contains('121.27')));
    expect(sent, isNot(contains('150 mm')));

    await tester.scrollUntilVisible(
      _key('journal-tidy-keep'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await _tap(tester, 'journal-tidy-keep');
    expect(await _notesText(tester), _note);

    // Second time: no disclosure again.
    await _tap(tester, 'journal-tidy');
    expect(_key('journal-tidy-payload'), findsNothing);
    expect(transport.bodies, hasLength(2));
    await _tap(tester, 'journal-tidy-accept');
    expect(await _notesText(tester), _tidied);
    expect(journal.byId('e1')!.notes, _note, reason: 'not saved yet');
    await _tap(tester, 'journal-save');
    expect(journal.byId('e1')!.notes, _tidied);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancelling the disclosure sends nothing', (
    WidgetTester tester,
  ) async {
    final _Transport transport = _Transport();
    await _pump(tester, transport: transport);
    await _tap(tester, 'journal-tidy');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(transport.bodies, isEmpty);
  });

  testWidgets('a cut-off or failed reply cannot replace the note', (
    WidgetTester tester,
  ) async {
    final _Transport transport = _Transport()..stopReason = 'max_tokens';
    await _pump(tester, transport: transport);
    await _tap(tester, 'journal-tidy');
    await _tap(tester, 'journal-tidy-send');
    expect(_key('journal-tidy-error'), findsOneWidget);
    expect(_key('journal-tidy-accept'), findsNothing);

    transport.status = 529;
    await _tap(tester, 'journal-tidy-retry');
    expect(_key('journal-tidy-error'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without a key it explains how to add one', (
    WidgetTester tester,
  ) async {
    final _Transport transport = _Transport();
    await _pump(tester, transport: transport, withKey: false);
    await _tap(tester, 'journal-tidy');
    expect(find.textContaining('console.anthropic.com'), findsOneWidget);
    await _tap(tester, 'journal-tidy-open-settings');
    expect(find.byType(AiSettingsPage), findsOneWidget);
    expect(transport.bodies, isEmpty);
  });

  testWidgets('invented numbers are pointed out, also in red light', (
    WidgetTester tester,
  ) async {
    final _Transport transport = _Transport()..reply = 'M42，亮度 4.0 等。';
    await _pump(tester, transport: transport, appearance: Appearance.red);
    await _tap(tester, 'journal-tidy');
    await _tap(tester, 'journal-tidy-send');
    await tester.scrollUntilVisible(
      _key('journal-tidy-numbers'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('4.0'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
