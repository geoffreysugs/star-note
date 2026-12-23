import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Locale;
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/journal/journal.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/features/journal/journal_controller.dart';
import 'package:star_note/features/journal/journal_format.dart';
import 'package:star_note/features/journal/journal_media.dart';
import 'package:star_note/l10n/generated/app_localizations.dart';

import 'journal_fixtures.dart';

class _FakePicker implements JournalPhotoPicker {
  _FakePicker(this.result);

  PickedImage? result;
  int calls = 0;

  @override
  Future<PickedImage?> pickImage({String? title, String? filterLabel}) async {
    calls++;
    return result;
  }
}

class _FailingStore extends MemoryJournalStore {
  bool failQuery = false;
  bool failSave = false;

  @override
  Future<List<JournalEntry>> query([
    JournalQuery query = const JournalQuery(),
  ]) async {
    if (failQuery) {
      throw const FileSystemException('locked');
    }
    return super.query(query);
  }

  @override
  Future<void> save(JournalEntry entry) async {
    if (failSave) {
      throw const FileSystemException('disk full');
    }
    return super.save(entry);
  }
}

class _BlockingStore extends MemoryJournalStore {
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

void main() {
  late Directory tmp;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('sn_journal_');
  });

  tearDown(() {
    try {
      tmp.deleteSync(recursive: true);
    } on FileSystemException {
      // Windows may hold a handle briefly; leftovers are in %TEMP%.
    }
  });

  File writeFile(String relative, List<int> bytes) {
    final File f = File('${tmp.path}${Platform.pathSeparator}$relative');
    f.parent.createSync(recursive: true);
    f.writeAsBytesSync(bytes);
    return f;
  }

  group('JournalMediaStore', () {
    test('extensionOf and isOwnedPath', () {
      expect(JournalMediaStore.extensionOf(r'C:\pics\M42.JPG'), 'jpg');
      expect(JournalMediaStore.extensionOf('/a/b.tar.png'), 'png');
      expect(JournalMediaStore.extensionOf('/a/.hidden'), '');
      expect(JournalMediaStore.extensionOf('/a/noext'), '');
      expect(JournalMediaStore.extensionOf('/a/trailing.'), '');

      expect(JournalMediaStore.isOwnedPath('journal_media/j-1.jpg'), isTrue);
      expect(
        JournalMediaStore.isOwnedPath('journal_media/../user.sqlite'),
        isFalse,
      );
      expect(JournalMediaStore.isOwnedPath('journal_media/a/b.jpg'), isFalse);
      // Stored paths always use '/', so a backslash form is not ours.
      expect(JournalMediaStore.isOwnedPath(r'journal_media\x.jpg'), isFalse);
      expect(JournalMediaStore.isOwnedPath(r'journal_media/..\x.jpg'), isFalse);
      expect(JournalMediaStore.isOwnedPath('journal_media/C:x.jpg'), isFalse);
      expect(JournalMediaStore.isOwnedPath('journal_media/'), isFalse);
      expect(JournalMediaStore.isOwnedPath('journal_media/..'), isFalse);
      expect(JournalMediaStore.isOwnedPath(r'C:\Users\me\m42.jpg'), isFalse);
      expect(JournalMediaStore.isOwnedPath('other/j-1.jpg'), isFalse);
    });

    test(
      'importPhoto copies into journal_media and leaves the source',
      () async {
        final File source = writeFile('src/M42 night.JPEG', <int>[
          0xFF,
          0xD8,
          0xFF,
          4,
        ]);
        final JournalMediaStore media = JournalMediaStore(
          Directory('${tmp.path}${Platform.pathSeparator}app'),
        );
        final String rel = await media.importPhoto(source.path, id: 'j-abc_1');
        expect(rel, 'journal_media/j-abc_1.jpeg');
        final File copied = media.resolve(rel);
        expect(copied.existsSync(), isTrue);
        expect(copied.readAsBytesSync(), <int>[0xFF, 0xD8, 0xFF, 4]);
        expect(source.existsSync(), isTrue);
        expect(File('${copied.path}.part').existsSync(), isFalse);

        // Re-import under the same id replaces the file.
        final File other = writeFile('src/other.jpeg', <int>[0xFF, 0xD8, 0xFF]);
        await media.importPhoto(other.path, id: 'j-abc_1');
        expect(copied.readAsBytesSync(), <int>[0xFF, 0xD8, 0xFF]);
      },
    );

    test(
      'importPhoto rejects bad type, missing file, large file, bad id',
      () async {
        final JournalMediaStore media = JournalMediaStore(tmp, maxBytes: 8);
        final File txt = writeFile('notes.txt', <int>[1]);
        final File big = writeFile('big.png', List<int>.filled(9, 0));
        final File ok = writeFile('ok.png', <int>[
          0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
        ]);
        // Text renamed to .jpg: right extension, not an image.
        final File fake = writeFile('notphoto.jpg', 'hello\n'.codeUnits);

        Future<JournalMediaError> errorOf(Future<Object?> f) async {
          try {
            await f;
          } on JournalMediaException catch (e) {
            return e.error;
          }
          fail('expected JournalMediaException');
        }

        expect(
          await errorOf(media.importPhoto(txt.path, id: 'a')),
          JournalMediaError.unsupportedType,
        );
        expect(
          await errorOf(media.importPhoto(fake.path, id: 'fake')),
          JournalMediaError.unsupportedType,
        );
        expect(media.resolve('journal_media/fake.jpg').existsSync(), isFalse);
        expect(
          await errorOf(
            media.importPhoto(
              '${tmp.path}${Platform.pathSeparator}gone.png',
              id: 'a',
            ),
          ),
          JournalMediaError.notFound,
        );
        expect(
          await errorOf(media.importPhoto(big.path, id: 'a')),
          JournalMediaError.tooLarge,
        );
        expect(
          () => media.importPhoto(ok.path, id: '../evil'),
          throwsArgumentError,
        );
        expect(
          await media.importPhoto(ok.path, id: 'fine'),
          'journal_media/fine.png',
        );
      },
    );

    test('looksLikeImage accepts every supported format', () {
      expect(JournalMediaStore.looksLikeImage('GIF89a'.codeUnits), isTrue);
      expect(JournalMediaStore.looksLikeImage('BM123456'.codeUnits), isTrue);
      expect(
        JournalMediaStore.looksLikeImage('RIFF0000WEBP'.codeUnits),
        isTrue,
      );
      expect(
        JournalMediaStore.looksLikeImage('RIFF0000WAVE'.codeUnits),
        isFalse,
      );
      expect(JournalMediaStore.looksLikeImage(const <int>[]), isFalse);
    });

    test('deleteOwned only removes files inside journal_media', () async {
      final JournalMediaStore media = JournalMediaStore(tmp);
      final File outside = writeFile('keep.jpg', <int>[1]);
      final File inside = writeFile('journal_media/j-1.jpg', <int>[1]);

      expect(await media.deleteOwned(outside.path), isFalse);
      expect(await media.deleteOwned('journal_media/../keep.jpg'), isFalse);
      expect(outside.existsSync(), isTrue);

      expect(await media.deleteOwned('journal_media/j-1.jpg'), isTrue);
      expect(inside.existsSync(), isFalse);
      expect(await media.deleteOwned('journal_media/j-1.jpg'), isFalse);
    });

    test('deleteTemporaryPick only removes pick-* in journal_import', () async {
      final File pick = writeFile('cache/journal_import/pick-1.jpg', <int>[1]);
      final File other = writeFile('cache/journal_import/mine.jpg', <int>[1]);
      final File wrongDir = writeFile('cache/photos/pick-2.jpg', <int>[1]);

      await JournalMediaStore.deleteTemporaryPick(pick.path);
      await JournalMediaStore.deleteTemporaryPick(other.path);
      await JournalMediaStore.deleteTemporaryPick(wrongDir.path);

      expect(pick.existsSync(), isFalse);
      expect(other.existsSync(), isTrue);
      expect(wrongDir.existsSync(), isTrue);
    });
  });

  group('JournalFormat', () {
    final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
    final AppLocalizations zh = lookupAppLocalizations(
      const Locale('zh', 'TW'),
    );

    test('utcForNightClock maps evening, after-midnight, high-latitude '
        'post-06:00 and solar clocks', () {
      const LocalDate night = LocalDate(2026, 12, 14);
      expect(
        JournalFormat.utcForNightClock(night, 22, 30, 'Asia/Taipei'),
        DateTime.utc(2026, 12, 14, 14, 30),
      );
      // 01:15 belongs to the same observing night, next calendar day.
      expect(
        JournalFormat.utcForNightClock(night, 1, 15, 'Asia/Taipei'),
        DateTime.utc(2026, 12, 14, 17, 15),
      );
      // Summer time in New York (UTC-4).
      expect(
        JournalFormat.utcForNightClock(
          const LocalDate(2026, 7, 4),
          23,
          0,
          'America/New_York',
        ),
        DateTime.utc(2026, 7, 5, 3),
      );
      // Round trip with the entry's observing date.
      final DateTime utc = JournalFormat.utcForNightClock(
        night,
        3,
        40,
        'Asia/Taipei',
      );
      expect(LocalDate.forObservingInstant(utc, 'Asia/Taipei'), night);

      // High-latitude winter morning (Oslo, UTC+1): 07:10 before sunrise
      // still belongs to the previous evening's observing night. The bundled
      // tz database has no 'Europe/Oslo' link; the app's zone grid maps
      // Norway to the canonical 'Europe/Berlin'.
      const LocalDate osloNight = LocalDate(2026, 12, 20);
      expect(
        JournalFormat.utcForNightClock(osloNight, 7, 10, 'Europe/Berlin'),
        DateTime.utc(2026, 12, 21, 6, 10),
      );
      // Same night: 02:00 and 05:00 land on Dec 21 regardless of prior time.
      expect(
        JournalFormat.utcForNightClock(osloNight, 2, 0, 'Europe/Berlin'),
        DateTime.utc(2026, 12, 21, 1),
      );
      expect(
        JournalFormat.utcForNightClock(osloNight, 5, 0, 'Europe/Berlin'),
        DateTime.utc(2026, 12, 21, 4),
      );
      // Early winter dusk at 16:30 stays on Dec 20.
      expect(
        JournalFormat.utcForNightClock(osloNight, 16, 30, 'Europe/Berlin'),
        DateTime.utc(2026, 12, 20, 15, 30),
      );
      // Spectrum sessions share the noon-to-noon night cutoff.
      expect(
        JournalFormat.utcForNightClock(
          osloNight,
          7,
          10,
          'Europe/Berlin',
          kind: JournalObservationKind.spectrum,
        ),
        DateTime.utc(2026, 12, 21, 6, 10),
      );
      // Solar entries use the 06:00 cutoff so morning sessions stay on the
      // same calendar day.
      expect(
        JournalFormat.utcForNightClock(
          osloNight,
          10,
          30,
          'Asia/Taipei',
          kind: JournalObservationKind.solar,
        ),
        DateTime.utc(2026, 12, 20, 2, 30),
      );
      expect(
        JournalFormat.utcForNightClock(
          osloNight,
          6,
          0,
          'Asia/Taipei',
          kind: JournalObservationKind.solar,
        ),
        DateTime.utc(2026, 12, 19, 22),
      );
      expect(
        JournalFormat.utcForNightClock(
          osloNight,
          5,
          30,
          'Asia/Taipei',
          kind: JournalObservationKind.solar,
        ),
        DateTime.utc(2026, 12, 20, 21, 30),
      );

      // Anchor on the morning of `night` itself (e.g. logged after 06:00 when
      // TonightPage already rolled over to the new observing date) keeps the
      // 06:00 cutoff so morning edits stay on `night` instead of jumping +1d.
      const LocalDate dec21 = LocalDate(2026, 12, 21);
      final DateTime taipeiMorningAnchor = DateTime.utc(2026, 12, 21, 1);
      expect(
        JournalFormat.utcForNightClock(
          dec21,
          9,
          30,
          'Asia/Taipei',
          anchorUtc: taipeiMorningAnchor,
        ),
        DateTime.utc(2026, 12, 21, 1, 30),
      );
      expect(
        JournalFormat.utcForNightClock(
          dec21,
          2,
          0,
          'Asia/Taipei',
          anchorUtc: taipeiMorningAnchor,
        ),
        DateTime.utc(2026, 12, 21, 18),
      );
      expect(
        JournalFormat.utcForNightClock(
          dec21,
          23,
          0,
          'Asia/Taipei',
          anchorUtc: taipeiMorningAnchor,
        ),
        DateTime.utc(2026, 12, 21, 15),
      );

      // Oslo morning logged under the rolled-over eveningDate (12/21) stays on
      // 12/21 when edited.
      final DateTime osloMorningAnchor = DateTime.utc(2026, 12, 21, 6, 10);
      expect(
        JournalFormat.utcForNightClock(
          dec21,
          7,
          10,
          'Europe/Berlin',
          anchorUtc: osloMorningAnchor,
        ),
        DateTime.utc(2026, 12, 21, 6, 10),
      );
      expect(
        JournalFormat.utcForNightClock(
          dec21,
          7,
          30,
          'Europe/Berlin',
          anchorUtc: osloMorningAnchor,
        ),
        DateTime.utc(2026, 12, 21, 6, 30),
      );

      // Anchor inside the normal noon-to-noon window (16:30 on 12/20) keeps
      // the 12:00 cutoff so 05:00 still maps to 12/21.
      expect(
        JournalFormat.utcForNightClock(
          osloNight,
          5,
          0,
          'Europe/Berlin',
          anchorUtc: DateTime.utc(2026, 12, 20, 15, 30),
        ),
        DateTime.utc(2026, 12, 21, 4),
      );
    });

    test('displayName prefers locale name and maps planets', () {
      final JournalTarget m42 = JournalTarget(
        id: 'NGC1976',
        designation: 'M42',
        englishName: 'Orion Nebula',
        chineseName: '獵戶座大星雲',
      );
      expect(
        JournalFormat.displayName(m42, en, const Locale('en')),
        'Orion Nebula',
      );
      expect(
        JournalFormat.displayName(m42, zh, const Locale('zh', 'TW')),
        '獵戶座大星雲',
      );
      final JournalTarget jupiter = JournalTarget(
        id: 'body:jupiter',
        designation: '♃',
      );
      expect(JournalFormat.bodyOf(jupiter), Body.jupiter);
      expect(
        JournalFormat.displayName(jupiter, en, const Locale('en')),
        en.bodyJupiter,
      );
      final JournalTarget bare = JournalTarget(
        id: 'X1',
        designation: 'NGC 7000',
      );
      expect(
        JournalFormat.displayName(bare, en, const Locale('en')),
        'NGC 7000',
      );
      expect(
        JournalFormat.bodyOf(
          JournalTarget(id: 'body:nothing', designation: '?'),
        ),
        isNull,
      );
    });

    test('parseSky, notesExcerpt and ratingsShort', () {
      expect(JournalFormat.parseSky(''), isNull);
      expect(JournalFormat.parseSky('  '), isNull);
      expect(JournalFormat.parseSky('21.35'), 21.35);
      expect(JournalFormat.parseSky('21,4'), 21.4);
      expect(JournalFormat.parseSky('9.9')!.isNaN, isTrue);
      expect(JournalFormat.parseSky('25.1')!.isNaN, isTrue);
      expect(JournalFormat.parseSky('abc')!.isNaN, isTrue);

      expect(JournalFormat.notesExcerpt('  '), isNull);
      expect(JournalFormat.notesExcerpt('first\nsecond'), 'first');
      expect(
        JournalFormat.notesExcerpt('星' * 100, maxChars: 10),
        '${'星' * 10}…',
      );

      final JournalEntry e = journalEntry(id: 'e1', seeing: 3, transparency: 4);
      expect(JournalFormat.ratingsShort(e), 'S3 T4');
      expect(JournalFormat.ratingsShort(journalEntry(id: 'e2')), isNull);
    });

    test('moon, weather and equipment labels', () {
      final JournalEntry e = journalEntry(id: 'e1');
      expect(JournalFormat.moonLabel(e.moon, en), contains('%'));
      expect(JournalFormat.weatherLabel(null, en), en.journalWeatherNone);
      final JournalWeatherSnapshot w = JournalWeatherSnapshot(
        cloudCoverPct: 40,
        effectiveCloudPct: 12.4,
        relativeHumidityPct: 81,
      );
      expect(JournalFormat.weatherLabel(w, en), 'cloud 12% · humidity 81%');
      expect(
        JournalFormat.equipmentLabel(JournalEquipmentSnapshot(name: ''), en),
        en.journalEquipmentNakedEye,
      );
      expect(
        JournalFormat.equipmentLabel(
          JournalEquipmentSnapshot(name: '', apertureMm: 150),
          zh,
        ),
        '口徑 150 mm',
      );
      final JournalMoonSnapshot below = JournalMoonSnapshot(
        phaseAngleDeg: 90,
        illuminatedFraction: 0.5,
        isWaxing: true,
        altitudeDeg: -12,
      );
      expect(JournalFormat.moonLabel(below, en), contains(en.journalMoonBelow));
    });
  });

  group('JournalController', () {
    test('load sorts newest first and survives a failing store', () async {
      final _FailingStore store = _FailingStore();
      await store.save(
        journalEntry(id: 'old', at: DateTime.utc(2026, 11, 1, 14)),
      );
      await store.save(
        journalEntry(id: 'new', at: DateTime.utc(2026, 12, 1, 14)),
      );
      final JournalController c = JournalController(store: store);
      addTearDown(c.dispose);
      await c.load();
      expect(c.loaded, isTrue);
      expect(c.entries.map((JournalEntry e) => e.id), <String>['new', 'old']);

      store.failQuery = true;
      await c.load();
      expect(c.loadFailed, isTrue);
      expect(c.entries, isEmpty);
    });

    test(
      'quickLog stamps now during the night, planned time otherwise',
      () async {
        final TonightPlan plan = buildPlan();
        final PlannedTarget m42 = plan.targets.firstWhere(
          (PlannedTarget t) => t.candidate.id == 'NGC1976',
        );
        final DateTime inNight = plan.viewport.start.add(
          const Duration(hours: 2),
        );
        int seq = 0;
        final JournalController c = JournalController(
          newId: () => 'id-${++seq}',
          clock: () => inNight,
        );
        addTearDown(c.dispose);
        await c.load();

        expect(c.quickLogTime(plan, m42), inNight.toUtc());
        final JournalEntry? e = await c.quickLog(plan: plan, target: m42);
        expect(e, isNotNull);
        expect(e!.id, 'id-1');
        expect(e.observedAtUtc, inNight.toUtc());
        expect(e.observingDate, plan.eveningDate);
        expect(e.target.messierNumber, 42);
        expect(e.site.name, plan.site.name);
        expect(e.skyMpsas, isNotNull);
        expect(c.entryForTarget('ngc1976', plan.eveningDate)?.id, 'id-1');
        expect(c.loggedTargetIds(plan.eveningDate), <String>{'NGC1976'});
        expect(
          c.entryForTarget('NGC1976', plan.eveningDate.addDays(1)),
          isNull,
        );

        // Logging an earlier night afterwards uses the planned time.
        final JournalController later = JournalController(
          clock: () => plan.viewport.end.add(const Duration(days: 3)),
        );
        addTearDown(later.dispose);
        expect(later.quickLogTime(plan, m42), m42.effectiveTime.toUtc());
      },
    );

    test(
      'quickLog falls back to the night Moon when the sample fails',
      () async {
        final TonightPlan plan = buildPlan();
        final JournalController c = JournalController(
          clock: () => plan.viewport.start.add(const Duration(hours: 1)),
          moonProvider: (DateTime utc, Observer o) =>
              throw StateError('engine unavailable'),
        );
        addTearDown(c.dispose);
        final JournalEntry? e = await c.quickLog(
          plan: plan,
          target: plan.targets.first,
        );
        expect(e, isNotNull);
        expect(e!.moon.illuminatedFraction, plan.moon.illuminatedFraction);
      },
    );

    test(
      'concurrent quickLog calls for the same target save only once',
      () async {
        final TonightPlan plan = buildPlan();
        final PlannedTarget m42 = plan.targets.firstWhere(
          (PlannedTarget t) => t.candidate.id == 'NGC1976',
        );
        final _BlockingStore store = _BlockingStore()..gate = Completer<void>();
        final JournalController c = JournalController(
          store: store,
          clock: () => plan.viewport.start.add(const Duration(hours: 2)),
        );
        addTearDown(c.dispose);
        await c.load();

        final Future<JournalEntry?> first = c.quickLog(plan: plan, target: m42);
        expect(c.isLogging('NGC1976', plan.eveningDate), isTrue);

        final Future<JournalEntry?> second = c.quickLog(
          plan: plan,
          target: m42,
        );
        expect(await second, isNull);
        expect(store.saveCalls, 1);

        store.gate!.complete();
        final JournalEntry? saved = await first;
        expect(saved, isNotNull);
        expect(c.isLogging('NGC1976', plan.eveningDate), isFalse);
        expect(c.entries, hasLength(1));
        expect(store.saveCalls, 1);

        // A subsequent call returns the existing entry without saving again.
        final JournalEntry? again = await c.quickLog(plan: plan, target: m42);
        expect(again?.id, saved!.id);
        expect(store.saveCalls, 1);
      },
    );

    test('save and delete clean up owned photos only', () async {
      final JournalMediaStore media = JournalMediaStore(tmp);
      final File a = writeFile('journal_media/a.jpg', <int>[1]);
      final File b = writeFile('journal_media/b.jpg', <int>[1]);
      final File external = writeFile('external.jpg', <int>[1]);
      final JournalController c = JournalController(media: media);
      addTearDown(c.dispose);

      final JournalEntry e = journalEntry(id: 'e1').copyWith(
        attachments: <JournalAttachment>[
          JournalAttachment(
            id: 'a',
            kind: JournalAttachmentKind.photo,
            localPath: 'journal_media/a.jpg',
          ),
          JournalAttachment(
            id: 'b',
            kind: JournalAttachmentKind.photo,
            localPath: 'journal_media/b.jpg',
          ),
          JournalAttachment(
            id: 'x',
            kind: JournalAttachmentKind.photo,
            localPath: external.path,
          ),
        ],
      );
      expect(await c.save(e), isTrue);

      // Drop photo a and the external one: a is deleted, external kept.
      expect(
        await c.save(
          e.copyWith(attachments: <JournalAttachment>[e.attachments[1]]),
        ),
        isTrue,
      );
      expect(a.existsSync(), isFalse);
      expect(b.existsSync(), isTrue);
      expect(external.existsSync(), isTrue);

      expect(await c.delete('e1'), isTrue);
      expect(b.existsSync(), isFalse);
      expect(c.entries, isEmpty);
      expect(await c.store.findById('e1'), isNull);
    });

    test(
      'a failed save keeps the previous list and flags saveFailed',
      () async {
        final _FailingStore store = _FailingStore();
        final JournalController c = JournalController(store: store);
        addTearDown(c.dispose);
        await c.save(journalEntry(id: 'e1', notes: 'first'));
        store.failSave = true;
        expect(await c.save(journalEntry(id: 'e1', notes: 'second')), isFalse);
        expect(c.saveFailed, isTrue);
        expect(c.byId('e1')!.notes, 'first');
        store.failSave = false;
        expect(await c.save(journalEntry(id: 'e1', notes: 'third')), isTrue);
        expect(c.saveFailed, isFalse);
      },
    );

    test('counts, distinct targets and in-memory search', () async {
      final JournalController c = JournalController();
      addTearDown(c.dispose);
      await c.save(journalEntry(id: '1', at: DateTime.utc(2026, 12, 14, 14)));
      await c.save(
        journalEntry(
          id: '2',
          at: DateTime.utc(2026, 12, 14, 15),
          targetId: 'NGC0224',
          designation: 'M31',
          notes: 'dust lane visible',
        ),
      );
      await c.save(journalEntry(id: '3', at: DateTime.utc(2026, 12, 20, 13)));
      await c.save(journalEntry(id: '4', at: DateTime.utc(2027, 1, 2, 13)));

      final Map<LocalDate, int> dec = c.countsForMonth(2026, 12);
      expect(dec[const LocalDate(2026, 12, 14)], 2);
      expect(dec[const LocalDate(2026, 12, 20)], 1);
      expect(dec.length, 2);
      expect(c.countsForMonth(2027, 1).length, 1);
      expect(c.distinctTargetCount, 2);
      expect(
        c
            .query(const JournalQuery(searchText: 'DUST'))
            .map((JournalEntry e) => e.id),
        <String>['2'],
      );
      expect(c.query(const JournalQuery(limit: 2)).length, 2);
    });

    test(
      'pickPhoto imports, deletes the temporary copy, handles cancel',
      () async {
        final JournalMediaStore media = JournalMediaStore(
          Directory('${tmp.path}${Platform.pathSeparator}app'),
        );
        final File temp = writeFile('cache/journal_import/pick-9.png', <int>[
          0xFF,
          0xD8,
          0xFF,
        ]);
        final _FakePicker picker = _FakePicker(
          PickedImage(path: temp.path, temporary: true),
        );
        final JournalController c = JournalController(
          media: media,
          picker: picker,
          newId: () => 'p1',
        );
        addTearDown(c.dispose);

        final JournalAttachment? a = await c.pickPhoto();
        expect(a, isNotNull);
        expect(a!.localPath, 'journal_media/p1.png');
        expect(a.kind, JournalAttachmentKind.photo);
        expect(media.resolve(a.localPath).readAsBytesSync(), <int>[
          0xFF,
          0xD8,
          0xFF,
        ]);
        expect(temp.existsSync(), isFalse);

        picker.result = null;
        expect(await c.pickPhoto(), isNull);

        await c.discardMedia(<String>[a.localPath]);
        expect(media.resolve(a.localPath).existsSync(), isFalse);

        final JournalController noMedia = JournalController(picker: picker);
        addTearDown(noMedia.dispose);
        expect(noMedia.canAttachPhotos, isFalse);
        await expectLater(
          noMedia.pickPhoto(),
          throwsA(
            isA<JournalMediaException>().having(
              (JournalMediaException e) => e.error,
              'error',
              JournalMediaError.unavailable,
            ),
          ),
        );
      },
    );
  });
}
