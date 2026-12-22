import 'dart:async';
import 'dart:io' show Directory;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/equipment/equipment_store.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/journal/journal.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/features/equipment/equipment_controller.dart';
import 'package:star_note/features/journal/journal_controller.dart';
import 'package:star_note/features/journal/journal_editor_page.dart';
import 'package:star_note/features/journal/journal_media.dart';
import 'package:star_note/features/journal/journal_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/settings/appearance_controller.dart';
import 'package:star_note/features/settings/locale_controller.dart';
import 'package:star_note/features/shell/app_shell.dart';
import 'package:star_note/features/tonight/tonight_controller.dart';
import 'package:star_note/features/tonight/tonight_page.dart';
import 'package:star_note/features/tonight/tonight_target_row.dart';
import 'package:star_note/ui/theme/palette.dart';

import 'journal_fixtures.dart';

class _FakeDataSource implements TonightDataSource {
  @override
  Future<List<CatalogCandidate>> loadCandidates() async => journalCandidates();

  @override
  Future<({SkyBrightness brightness, bool covered})> darkSkyAt(
    double latitudeDeg,
    double longitudeDeg,
  ) async => (brightness: SkyBrightness.fromBortle(3), covered: true);

  @override
  Future<void> dispose() async {}
}

/// Media store that never touches the disk (widget tests run in fake async).
class _FakeMedia extends JournalMediaStore {
  _FakeMedia() : super(Directory('Z:/star-note-test-none'));

  final List<String> deleted = <String>[];

  @override
  Future<String> importPhoto(String sourcePath, {required String id}) async =>
      'journal_media/$id.jpg';

  @override
  Future<bool> deleteOwned(String localPath) async {
    deleted.add(localPath);
    return true;
  }
}

class _FakePicker implements JournalPhotoPicker {
  JournalMediaException? error;

  @override
  Future<PickedImage?> pickImage({String? title, String? filterLabel}) async {
    if (error != null) {
      throw error!;
    }
    return const PickedImage(path: 'C:/photos/m42.jpg');
  }
}

class _DelayedSaveStore extends MemoryJournalStore {
  _DelayedSaveStore(super.initial);

  Completer<void>? gate;
  int saveCalls = 0;

  @override
  Future<void> save(JournalEntry entry) async {
    saveCalls++;
    final Completer<void>? g = gate;
    if (g != null) {
      await g.future;
    }
    return super.save(entry);
  }
}

class _Harness {
  _Harness(this.journal, this.equipment, this.media);

  final JournalController journal;
  final EquipmentController equipment;
  final _FakeMedia media;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  required Widget home,
  List<JournalEntry> entries = const <JournalEntry>[],
  JournalStore? journalStore,
  ExperienceLevel level = ExperienceLevel.beginner,
  Appearance appearance = Appearance.night,
  Locale locale = const Locale('en'),
  Size size = const Size(1440, 900),
  double textScale = 1,
  GlobalKey? boundaryKey,
  _FakePicker? picker,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final SiteController sites = SiteController(
    MemorySiteStore(
      SiteBook(sites: <ObservingSite>[journalSite], selectedId: 'hehuan'),
    ),
  );
  await sites.load();
  final EquipmentController equipment = EquipmentController(
    MemoryEquipmentStore(
      EquipmentBook(
        profiles: <EquipmentProfile>[
          EquipmentProfile(
            id: 'newton150',
            name: '150 mm f/5',
            opticsKind: OpticsKind.telescope,
            apertureMm: 150,
            focalLengthMm: 750,
          ),
        ],
        selectedId: 'newton150',
        experienceLevel: level,
      ),
    ),
  );
  await equipment.load();
  final _FakeMedia media = _FakeMedia();
  int seq = 0;
  final JournalController journal = JournalController(
    store: journalStore ?? MemoryJournalStore(entries),
    media: media,
    picker: picker ?? _FakePicker(),
    newId: () => 'new-${++seq}',
    clock: () => journalNow,
  );
  await journal.load();
  final AppearanceController appCtrl = AppearanceController(appearance);
  final LocaleController localeCtrl = LocaleController(locale);
  addTearDown(() {
    sites.dispose();
    equipment.dispose();
    journal.dispose();
    appCtrl.dispose();
    localeCtrl.dispose();
  });

  Widget app = StarNoteApp(
    appearanceController: appCtrl,
    localeController: localeCtrl,
    siteController: sites,
    equipmentController: equipment,
    journalController: journal,
    home: home,
  );
  if (textScale != 1) {
    app = MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: app,
    );
  }
  if (boundaryKey != null) {
    app = RepaintBoundary(key: boundaryKey, child: app);
  }
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
  return _Harness(journal, equipment, media);
}

TonightController _tonight() {
  final TonightController c = TonightController(
    dataSource: _FakeDataSource(),
    useIsolate: false,
    clock: () => journalNow,
  );
  addTearDown(c.dispose);
  return c;
}

List<JournalEntry> _seed() => <JournalEntry>[
  journalEntry(
    id: 'a',
    at: DateTime.utc(2026, 12, 14, 13, 40),
    notes: 'Trapezium split at 120x.\nSecond line.',
    seeing: 3,
    transparency: 4,
  ),
  journalEntry(
    id: 'b',
    at: DateTime.utc(2026, 12, 14, 15, 5),
    targetId: 'NGC0224',
    designation: 'M31',
    englishName: 'Andromeda Galaxy',
    chineseName: '仙女座星系',
    attachments: <JournalAttachment>[
      JournalAttachment(
        id: 'p1',
        kind: JournalAttachmentKind.photo,
        localPath: 'journal_media/p1.jpg',
      ),
    ],
  ),
  journalEntry(
    id: 'c',
    at: DateTime.utc(2026, 12, 2, 12),
    notes: 'Hazy, thin cloud.',
  ),
];

Future<int> _nonRedPixels(WidgetTester tester, GlobalKey key) async {
  final RenderRepaintBoundary boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final ui.Image image =
      await tester.runAsync<ui.Image>(boundary.toImage) as ui.Image;
  final ByteData? rgba = await tester.runAsync<ByteData?>(image.toByteData);
  final Uint8List bytes = rgba!.buffer.asUint8List();
  int bad = 0;
  for (int i = 0; i < bytes.length; i += 4) {
    if (bytes[i + 1] != 0 || bytes[i + 2] != 0) {
      bad++;
    }
  }
  return bad;
}

/// Scrolls [finder] into view and lets the scroll settle before tapping.
/// Lazily built lists have not created far-off children yet, so those are
/// scrolled to first through the topmost visible scrollable.
Future<void> _show(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> _openEntry(WidgetTester tester, String id) async {
  final Finder row = find.byKey(ValueKey<String>('journal-entry-$id'));
  await _show(tester, row);
  await tester.tap(row);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Night list Log button records the target and shows Logged', (
    WidgetTester tester,
  ) async {
    final _Harness h = await _pump(
      tester,
      home: TonightPage(
        controller: _tonight(),
        now: journalNow,
        liveNow: false,
      ),
    );

    final Finder log = find.byKey(
      const ValueKey<String>('tonight-log-NGC1976'),
    );
    await _show(tester, log);
    expect(
      find.descendant(of: log, matching: find.text('Log')),
      findsOneWidget,
    );
    await tester.tap(log);
    await tester.pumpAndSettle();

    expect(h.journal.entries, hasLength(1));
    final JournalEntry e = h.journal.entries.single;
    expect(e.target.id, 'NGC1976');
    expect(e.observedAtUtc, journalNow);
    expect(e.observingDate, const LocalDate(2026, 12, 14));
    expect(e.equipment.name, '150 mm f/5');
    expect(
      find.byKey(const ValueKey<String>('tonight-logged-snack')),
      findsOneWidget,
    );
    expect(find.text('Logged Orion Nebula at 21:30'), findsOneWidget);
    expect(
      find.descendant(of: log, matching: find.text('Logged')),
      findsOneWidget,
    );

    // A second tap opens the entry instead of logging twice.
    await _show(tester, log);
    await tester.tap(log);
    await tester.pumpAndSettle();
    expect(find.byType(JournalEditorPage), findsOneWidget);
    expect(h.journal.entries, hasLength(1));

    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Logged bar goes away so it cannot cover the editor buttons', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      home: TonightPage(
        controller: _tonight(),
        now: journalNow,
        liveNow: false,
      ),
    );
    final Finder log = find.byKey(
      const ValueKey<String>('tonight-log-NGC1976'),
    );
    final Finder snack = find.byKey(
      const ValueKey<String>('tonight-logged-snack'),
    );
    await _show(tester, log);
    await tester.tap(log);
    await tester.pumpAndSettle();
    expect(snack, findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(snack, findsNothing);
  });

  testWidgets('Double-tapping Log button while saving records only one entry', (
    WidgetTester tester,
  ) async {
    final _DelayedSaveStore store = _DelayedSaveStore(const <JournalEntry>[])
      ..gate = Completer<void>();
    final _Harness h = await _pump(
      tester,
      home: TonightPage(
        controller: _tonight(),
        now: journalNow,
        liveNow: false,
      ),
      journalStore: store,
    );

    final Finder log = find.byKey(
      const ValueKey<String>('tonight-log-NGC1976'),
    );
    await _show(tester, log);
    // Tap twice before the async store write finishes.
    await tester.tap(log);
    await tester.tap(log);
    store.gate!.complete();
    await tester.pumpAndSettle();

    expect(h.journal.entries, hasLength(1));
    expect(store.saveCalls, 1);
    expect(find.text('Could not save the entry.'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('tonight-logged-snack')),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Editor keeps high-latitude post-06:00 quickLog time on OK', (
    WidgetTester tester,
  ) async {
    final ObservingSite oslo = ObservingSite(
      id: 'oslo',
      name: 'Oslo',
      latitudeDeg: 59.9139,
      longitudeDeg: 10.7522,
      elevationM: 20,
      // Norway's canonical zone in the bundled tz database / zone grid.
      timeZoneId: 'Europe/Berlin',
    );
    final DateTime morningUtc = DateTime.utc(2026, 12, 21, 6, 10);
    final TonightPlan plan = TonightPlanner.build(
      site: oslo,
      eveningDate: const LocalDate(2026, 12, 20),
      instrument: Instrument.telescope(apertureMm: 150),
      darkSky: SkyBrightness.fromBortle(4),
      candidates: journalCandidates(),
    );
    final PlannedTarget m42 = plan.targets.firstWhere(
      (PlannedTarget t) => t.candidate.id == 'NGC1976',
    );
    final MemoryJournalStore store = MemoryJournalStore();
    final JournalController seeder = JournalController(
      store: store,
      newId: () => 'oslo-1',
      clock: () => morningUtc,
    );
    addTearDown(seeder.dispose);
    final JournalEntry? logged = await seeder.quickLog(plan: plan, target: m42);
    expect(logged, isNotNull);
    expect(logged!.observingDate, const LocalDate(2026, 12, 20));
    expect(logged.observedAtUtc, morningUtc);

    final _Harness h = await _pump(
      tester,
      home: const JournalEditorPage(entryId: 'oslo-1'),
      journalStore: store,
    );

    expect(find.text('2026-12-20  07:10'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('journal-change-time')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final Finder save = find.byKey(const ValueKey<String>('journal-save'));
    await _show(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(h.journal.byId('oslo-1')!.observedAtUtc, morningUtc);
    expect((await store.findById('oslo-1'))!.observedAtUtc, morningUtc);
  });

  testWidgets(
    'Editor keeps morning entry time on OK when observingDate rolled over',
    (WidgetTester tester) async {
      final ObservingSite oslo = ObservingSite(
        id: 'oslo',
        name: 'Oslo',
        latitudeDeg: 59.9139,
        longitudeDeg: 10.7522,
        elevationM: 20,
        timeZoneId: 'Europe/Berlin',
      );
      final DateTime morningUtc = DateTime.utc(2026, 12, 21, 6, 10);
      final TonightPlan plan = TonightPlanner.build(
        site: oslo,
        eveningDate: const LocalDate(2026, 12, 21),
        instrument: Instrument.telescope(apertureMm: 150),
        darkSky: SkyBrightness.fromBortle(4),
        candidates: journalCandidates(),
      );
      final PlannedTarget m42 = plan.targets.firstWhere(
        (PlannedTarget t) => t.candidate.id == 'NGC1976',
      );
      // Built with morningUtc: LocalDate.forObservingInstant rolls over at
      // 06:00 local, so observingDate is 2026-12-21 while observedAtUtc is
      // 07:10 on 2026-12-21.
      final JournalEntry logged = JournalEntryBuilder.fromTonightTarget(
        id: 'oslo-rolled-1',
        plan: plan,
        target: m42,
        observedAtUtc: morningUtc,
      );
      expect(logged.observingDate, const LocalDate(2026, 12, 21));
      expect(logged.observedAtUtc, morningUtc);

      final MemoryJournalStore store = MemoryJournalStore();
      await store.save(logged);

      final _Harness h = await _pump(
        tester,
        home: const JournalEditorPage(entryId: 'oslo-rolled-1'),
        journalStore: store,
      );

      expect(find.text('2026-12-21  07:10'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('journal-change-time')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      final Finder save = find.byKey(const ValueKey<String>('journal-save'));
      await _show(tester, save);
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(h.journal.byId('oslo-rolled-1')!.observedAtUtc, morningUtc);
      expect(
        (await store.findById('oslo-rolled-1'))!.observedAtUtc,
        morningUtc,
      );
    },
  );

  testWidgets('Journal list groups nights and follows the experience level', (
    WidgetTester tester,
  ) async {
    final _Harness h = await _pump(
      tester,
      home: const JournalPage(),
      entries: _seed(),
    );

    expect(find.text('3 entries · 2 targets'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('journal-night-2026-12-14')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('journal-night-2026-12-02')),
      findsOneWidget,
    );
    // Newest night first.
    expect(
      tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('journal-night-2026-12-14')),
          )
          .dy,
      lessThan(
        tester
            .getTopLeft(
              find.byKey(const ValueKey<String>('journal-night-2026-12-02')),
            )
            .dy,
      ),
    );
    expect(find.text('21:40'), findsOneWidget);
    // Beginner: first line of the notes, no figures.
    expect(find.text('Trapezium split at 120x.'), findsOneWidget);
    expect(find.text('No notes'), findsOneWidget);
    expect(find.textContaining('S3 T4'), findsNothing);
    expect(find.text('1 photos'), findsOneWidget);

    await h.equipment.setExperienceLevel(ExperienceLevel.advanced);
    await tester.pumpAndSettle();
    expect(find.textContaining('S3 T4'), findsOneWidget);
    expect(find.textContaining('21.4 mag/arcsec²'), findsWidgets);

    await tester.enterText(
      find.byKey(const ValueKey<String>('journal-search')),
      'hazy',
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('journal-entry-c')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('journal-entry-a')), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey<String>('journal-search')),
      'zzz',
    );
    await tester.pumpAndSettle();
    expect(find.text('No entries match this search.'), findsOneWidget);
  });

  testWidgets('Calendar marks observing nights and lists the chosen night', (
    WidgetTester tester,
  ) async {
    await _pump(tester, home: const JournalPage(), entries: _seed());

    await tester.tap(
      find.byKey(const ValueKey<String>('journal-view-calendar')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('journal-calendar')),
      findsOneWidget,
    );
    expect(find.text('December 2026'), findsOneWidget);
    // Newest night is preselected.
    expect(
      find.byKey(const ValueKey<String>('journal-night-2026-12-14')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('journal-entry-a')),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(
        find.byKey(const ValueKey<String>('journal-cal-2026-12-14')),
      ),
      matchesSemantics(
        label: '2026-12-14, 2 entries',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('journal-cal-2026-12-02')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('journal-entry-c')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('journal-entry-a')), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey<String>('journal-cal-2026-12-03')),
    );
    await tester.pumpAndSettle();
    expect(find.text('No entries on this night.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('journal-cal-next')));
    await tester.pumpAndSettle();
    expect(find.text('January 2027'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('journal-cal-2027-01-31')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('journal-cal-2026-12-14')),
      findsNothing,
    );
  });

  testWidgets('Editor saves ratings and notes, and deletes after confirming', (
    WidgetTester tester,
  ) async {
    final _Harness h = await _pump(
      tester,
      home: const JournalPage(),
      entries: _seed(),
    );
    await _openEntry(tester, 'c');

    expect(find.text('Not rated'), findsNWidgets(2));
    // Beginner hints are shown.
    expect(find.textContaining('How steady were the stars?'), findsOneWidget);
    // Sky field is advanced only.
    expect(
      find.byKey(const ValueKey<String>('journal-sky-field')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey<String>('journal-seeing-4')));
    await tester.tap(
      find.byKey(const ValueKey<String>('journal-transparency-2')),
    );
    await tester.pump();
    expect(find.text('Good'), findsOneWidget);
    expect(find.text('Below average'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey<String>('journal-notes-field')),
      'Hazy, thin cloud. M42 still bright.',
    );
    final Finder save = find.byKey(const ValueKey<String>('journal-save'));
    await _show(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.byType(JournalEditorPage), findsNothing);
    final JournalEntry saved = (await h.journal.store.findById('c'))!;
    expect(saved.seeingRating, 4);
    expect(saved.transparencyRating, 2);
    expect(saved.notes, 'Hazy, thin cloud. M42 still bright.');
    expect(saved.skyMpsas, 21.4);

    // Clearing a rating removes it.
    await _openEntry(tester, 'c');
    await tester.tap(
      find.byKey(const ValueKey<String>('journal-seeing-clear')),
    );
    await tester.pump();
    await _show(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(h.journal.byId('c')!.seeingRating, isNull);

    // Delete asks first; cancelling keeps the entry.
    await _openEntry(tester, 'b');
    final Finder delete = find.byKey(const ValueKey<String>('journal-delete'));
    await _show(tester, delete);
    await tester.tap(delete);
    await tester.pumpAndSettle();
    expect(find.text('Delete this entry?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(h.journal.byId('b'), isNotNull);

    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('journal-delete-confirm')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(JournalEditorPage), findsNothing);
    expect(h.journal.byId('b'), isNull);
    expect(await h.journal.store.findById('b'), isNull);
    expect(h.media.deleted, contains('journal_media/p1.jpg'));
    expect(find.text('2 entries · 1 targets'), findsOneWidget);
  });

  testWidgets('Leaving with unsaved changes asks, and drops photos added', (
    WidgetTester tester,
  ) async {
    final _Harness h = await _pump(
      tester,
      home: const JournalPage(),
      entries: _seed(),
    );
    await _openEntry(tester, 'a');

    // Unchanged: back leaves straight away.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(JournalEditorPage), findsNothing);

    await _openEntry(tester, 'a');
    final Finder add = find.byKey(const ValueKey<String>('journal-add-photo'));
    await _show(tester, add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('journal-photo-new-1')),
      findsOneWidget,
    );
    expect(find.text('Photo file not found'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.byType(JournalEditorPage), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('journal-discard-confirm')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(JournalEditorPage), findsNothing);
    expect(h.media.deleted, <String>['journal_media/new-1.jpg']);
    expect(h.journal.byId('a')!.attachments, isEmpty);

    // Adding then saving keeps the photo.
    await _openEntry(tester, 'a');
    await _show(tester, add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    final Finder save = find.byKey(const ValueKey<String>('journal-save'));
    await _show(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(h.journal.byId('a')!.photoPaths, <String>[
      'journal_media/new-2.jpg',
    ]);
    expect(h.media.deleted, hasLength(1));
  });

  testWidgets('Photo errors and sky validation are explained in words', (
    WidgetTester tester,
  ) async {
    final _FakePicker picker = _FakePicker()
      ..error = const JournalMediaException(JournalMediaError.unsupportedType);
    final _Harness h = await _pump(
      tester,
      home: const JournalPage(),
      entries: _seed(),
      level: ExperienceLevel.advanced,
      locale: const Locale('zh', 'TW'),
      picker: picker,
    );
    await _openEntry(tester, 'a');

    final Finder add = find.byKey(const ValueKey<String>('journal-add-photo'));
    await _show(tester, add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('請選 JPG、PNG、WebP、GIF 或 BMP 圖片。'), findsOneWidget);

    picker.error = const JournalMediaException(JournalMediaError.tooLarge);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('圖片超過 40 MB。'), findsOneWidget);

    // Advanced: the sky field is shown and validated.
    final Finder sky = find.byKey(const ValueKey<String>('journal-sky-field'));
    expect(sky, findsOneWidget);
    await tester.enterText(sky, '30');
    final Finder save = find.byKey(const ValueKey<String>('journal-save'));
    await _show(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('請輸入 10 到 25 之間的數值，或留空。'), findsOneWidget);
    expect(find.byType(JournalEditorPage), findsOneWidget);
    expect(h.journal.byId('a')!.skyMpsas, 21.4);

    await tester.enterText(sky, '20.85');
    await _show(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(h.journal.byId('a')!.skyMpsas, 20.85);
  });

  testWidgets('Empty journal explains how to start', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      home: const JournalPage(),
      locale: const Locale('zh', 'TW'),
    );
    expect(find.byKey(const ValueKey<String>('journal-empty')), findsOneWidget);
    expect(find.text('還沒有觀測紀錄'), findsOneWidget);
    expect(find.text('0 筆紀錄 · 0 個目標'), findsOneWidget);
  });

  testWidgets('Shell opens the journal from the rail and the compact menu', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      home: AppShell(
        tonightController: _tonight(),
        now: journalNow,
        liveNow: false,
      ),
      entries: _seed(),
    );
    await tester.tap(find.byKey(const ValueKey<String>('shell-rail-journal')));
    await tester.pumpAndSettle();
    expect(find.byType(JournalPage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(360, 780);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('shell-rail-journal')),
      findsNothing,
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('shell-utility-menu')).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('shell-menu-journal')));
    await tester.pumpAndSettle();
    expect(find.byType(JournalPage), findsOneWidget);
    expect(find.text('3 entries · 2 targets'), findsOneWidget);
  });

  group('layout', () {
    for (final (Size size, Locale locale, double scale, ExperienceLevel level)
        in <(Size, Locale, double, ExperienceLevel)>[
          (
            const Size(360, 780),
            const Locale('zh', 'TW'),
            1.45,
            ExperienceLevel.beginner,
          ),
          (
            const Size(360, 780),
            const Locale('en'),
            1.45,
            ExperienceLevel.advanced,
          ),
          (
            const Size(1440, 900),
            const Locale('en'),
            1.0,
            ExperienceLevel.advanced,
          ),
        ]) {
      testWidgets('list, calendar and editor fit at ${size.width.toInt()}px '
          '${locale.languageCode} ${scale}x ${level.name}', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          home: const JournalPage(),
          entries: _seed(),
          size: size,
          locale: locale,
          textScale: scale,
          level: level,
        );
        expect(tester.takeException(), isNull);

        await tester.tap(
          find.byKey(const ValueKey<String>('journal-view-calendar')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await _openEntry(tester, 'a');
        expect(tester.takeException(), isNull);
        final Finder add = find.byKey(
          const ValueKey<String>('journal-add-photo'),
        );
        await _show(tester, add);
        await tester.tap(add);
        await tester.pumpAndSettle();
        final Finder save = find.byKey(const ValueKey<String>('journal-save'));
        await _show(tester, save);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Night list with Log buttons fits at 360px zh', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        home: TonightPage(
          controller: _tonight(),
          now: journalNow,
          liveNow: false,
        ),
        size: const Size(360, 780),
        locale: const Locale('zh', 'TW'),
      );
      final Finder log = find.byKey(
        const ValueKey<String>('tonight-log-NGC1976'),
      );
      await _show(tester, log);
      await tester.tap(log);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: log, matching: find.text('已記錄')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 5));
    });

    // The full Night page at 145% hits a pre-existing overflow in the
    // summary card's top-pick chip (left for T3.11), so the row itself is
    // checked here.
    for (final ExperienceLevel level in ExperienceLevel.values) {
      testWidgets('Night row with Log button fits at 360px zh 1.45x '
          '${level.name}', (WidgetTester tester) async {
        final TonightPlan plan = buildPlan();
        await _pump(
          tester,
          size: const Size(360, 780),
          locale: const Locale('zh', 'TW'),
          textScale: 1.45,
          level: level,
          home: Scaffold(
            body: ListView(
              children: <Widget>[
                for (final PlannedTarget t in plan.targets)
                  for (final bool logged in <bool>[false, true])
                    TonightTargetRow(
                      target: t,
                      night: plan.night,
                      grid: plan.grid,
                      viewport: plan.viewport,
                      timeZoneId: plan.site.timeZoneId,
                      experienceLevel: level,
                      now: journalNow,
                      onTap: () {},
                      logged: logged,
                      onLog: () {},
                    ),
              ],
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('記錄'), findsWidgets);
        expect(find.text('已記錄'), findsWidgets);
        final String firstId = plan.targets.first.candidate.id;
        expect(
          tester.getSemantics(
            find
                .descendant(
                  of: find.byKey(ValueKey<String>('tonight-log-$firstId')),
                  matching: find.byType(InkWell),
                )
                .first,
          ),
          matchesSemantics(
            label: '記入觀測日誌',
            isButton: true,
            hasCheckedState: true,
            hasTapAction: true,
            isFocusable: true,
            hasFocusAction: true,
          ),
        );
      });
    }
  });

  testWidgets('Red-light mode: journal list, calendar, editor and Night row '
      'emit zero green or blue', (WidgetTester tester) async {
    final GlobalKey boundary = GlobalKey();
    await _pump(
      tester,
      home: const JournalPage(),
      entries: _seed(),
      appearance: Appearance.red,
      level: ExperienceLevel.advanced,
      size: const Size(900, 900),
      boundaryKey: boundary,
    );
    expect(await _nonRedPixels(tester, boundary), 0, reason: 'list');

    await tester.tap(
      find.byKey(const ValueKey<String>('journal-view-calendar')),
    );
    await tester.pumpAndSettle();
    expect(await _nonRedPixels(tester, boundary), 0, reason: 'calendar');

    await _openEntry(tester, 'b');
    await tester.tap(find.byKey(const ValueKey<String>('journal-seeing-5')));
    await tester.pump();
    expect(await _nonRedPixels(tester, boundary), 0, reason: 'editor top');
    final Finder save = find.byKey(const ValueKey<String>('journal-save'));
    await _show(tester, save);
    await tester.pumpAndSettle();
    expect(await _nonRedPixels(tester, boundary), 0, reason: 'editor bottom');
  });

  testWidgets('Red-light mode: Logged button on the Night list stays red', (
    WidgetTester tester,
  ) async {
    final GlobalKey boundary = GlobalKey();
    await _pump(
      tester,
      home: TonightPage(
        controller: _tonight(),
        now: journalNow,
        liveNow: false,
      ),
      appearance: Appearance.red,
      size: const Size(900, 900),
      boundaryKey: boundary,
    );
    final Finder log = find.byKey(
      const ValueKey<String>('tonight-log-NGC1976'),
    );
    await _show(tester, log);
    await tester.tap(log);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(await _nonRedPixels(tester, boundary), 0);
  });
}
