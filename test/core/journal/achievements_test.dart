import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/journal/journal.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/spectrum/spectral_lines.dart';

JournalSiteSnapshot _site({
  String? siteId = 'site-taipei',
  String name = 'Taipei',
  double lat = 25.033,
  double lon = 121.565,
  String tz = 'Asia/Taipei',
}) => JournalSiteSnapshot(
  siteId: siteId,
  name: name,
  latitudeDeg: lat,
  longitudeDeg: lon,
  elevationM: 12,
  timeZoneId: tz,
);

JournalTarget _target({
  String id = 'NGC1976',
  String designation = 'M42',
  String? secondary = 'NGC 1976',
  TargetCategory? category = TargetCategory.nebula,
  int? messier = 42,
  int? caldwell,
  String? spectralType,
  JournalObservationKind kind = JournalObservationKind.night,
}) => JournalTarget(
  id: id,
  designation: designation,
  secondaryDesignation: secondary,
  category: category,
  messierNumber: messier,
  caldwellNumber: caldwell,
  spectralType: spectralType,
  observationKind: kind,
);

JournalEntry _entry(
  String id,
  DateTime utc, {
  JournalTarget? target,
  JournalSiteSnapshot? site,
  int? seeing,
  int? transparency,
  double? sky,
  List<JournalAttachment> attachments = const <JournalAttachment>[],
}) => JournalEntry(
  id: id,
  observedAtUtc: utc,
  target: target ?? _target(),
  site: site ?? _site(),
  equipment: JournalEquipmentSnapshot(name: '80mm APO'),
  moon: JournalMoonSnapshot(
    phaseAngleDeg: 10,
    illuminatedFraction: 0.05,
    isWaxing: true,
  ),
  seeingRating: seeing,
  transparencyRating: transparency,
  skyMpsas: sky,
  attachments: attachments,
);

JournalTarget _messier(int n) =>
    _target(id: 'M$n-id', designation: 'M$n', secondary: null, messier: n);

JournalTarget _star(String id, String sp) => _target(
  id: id,
  designation: id,
  secondary: null,
  category: TargetCategory.star,
  messier: null,
  spectralType: sp,
);

JournalTarget _sun({
  JournalObservationKind kind = JournalObservationKind.solar,
}) => _target(
  id: 'body:sun',
  designation: '☉',
  secondary: null,
  category: TargetCategory.planet,
  messier: null,
  kind: kind,
);

/// UTC instant of a Taipei (UTC+8) wall-clock time.
DateTime _taipei(int y, int m, int d, [int h = 21, int min = 0]) =>
    DateTime.utc(y, m, d, h - 8, min);

void main() {
  group('Herschel400 data', () {
    test('has 400 rows in strictly ascending NGC order', () {
      expect(Herschel400.objects, hasLength(Herschel400.size));
      for (int i = 1; i < Herschel400.objects.length; i++) {
        expect(
          Herschel400.objects[i].ngc,
          greaterThan(Herschel400.objects[i - 1].ngc),
          reason: 'row $i',
        );
      }
      final Set<String> labels = <String>{
        for (final HerschelObject o in Herschel400.objects) o.label,
      };
      expect(labels, hasLength(400));
      final List<int> all = <int>[
        for (final HerschelObject o in Herschel400.objects) ...o.ngcNumbers,
      ];
      // 400 rows + 2 paired numbers + 8 catalogue aliases; NGC 6882 (also the
      // entry for NGC 6885) and NGC 2371 (also for 2372) belong to two rows.
      expect(all, hasLength(410));
      expect(all.toSet(), hasLength(408));
    });

    test('matches the Astronomical League website list', () {
      final Set<int> official = <int>{
        for (final String line in File(
          'test/fixtures/herschel400_al.txt',
        ).readAsLinesSync())
          if (line.isNotEmpty && !line.startsWith('#')) int.parse(line),
      };
      expect(official, hasLength(400));
      expect(<int>{
        // The League files M76 under its second number.
        for (final HerschelObject o in Herschel400.objects)
          o.ngc == 650 ? 651 : o.ngc,
      }, official);
    });

    test('lookup answers for paired and catalogue numbers', () {
      List<String> rows(int ngc) => <String>[
        for (final HerschelObject o in Herschel400.rowsForNgc(ngc)) o.label,
      ];
      expect(rows(650), <String>['NGC 650/651']);
      expect(rows(651), <String>['NGC 650/651']);
      expect(rows(2371), <String>['NGC 2371', 'NGC 2372']);
      expect(rows(2372), <String>['NGC 2372']);
      expect(rows(4039), <String>['NGC 4038/4039']);
      expect(rows(40), <String>['NGC 40']);
      expect(rows(2239), <String>['NGC 2244']);
      expect(rows(2244), <String>['NGC 2244']);
      expect(rows(6882), <String>['NGC 6882', 'NGC 6885']);
      expect(rows(7814), <String>['NGC 7814']);
      expect(rows(1750), isEmpty, reason: 'printed manual only');
      expect(rows(224), isEmpty, reason: 'M31 is not on the list');
      expect(rows(0), isEmpty);
      expect(
        () => Herschel400.rowsForNgc(40).add(Herschel400.objects.last),
        throwsUnsupportedError,
      );
    });

    test('every row can be logged from the bundled OpenNGC catalogue', () {
      final Map<String, Object?> json = jsonDecode(
        File('assets/data/dso.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final Set<String> ids = <String>{
        for (final Object? o in json['objects']! as List<Object?>)
          (o! as Map<String, Object?>)['id']! as String,
      };
      String id(int ngc) => 'NGC${ngc.toString().padLeft(4, '0')}';
      final List<String> missing = <String>[
        for (final HerschelObject o in Herschel400.objects)
          if (!ids.contains(id(o.catalogueNgc ?? o.ngc))) o.label,
      ];
      expect(missing, isEmpty);
      // Aliases are only for numbers the catalogue folds into another entry.
      final List<String> needless = <String>[
        for (final HerschelObject o in Herschel400.objects)
          if (o.catalogueNgc != null && ids.contains(id(o.ngc))) o.label,
      ];
      expect(needless, isEmpty);
    });
  });

  group('AchievementMatcher', () {
    test('uses structured catalogue numbers first', () {
      final JournalTarget t = _target(
        id: 'NGC0869',
        designation: 'C14',
        secondary: 'NGC 869',
        category: TargetCategory.cluster,
        messier: null,
        caldwell: 14,
      );
      expect(AchievementMatcher.messierNumber(t), isNull);
      expect(AchievementMatcher.caldwellNumber(t), 14);
      expect(AchievementMatcher.ngcNumber(t), 869);
    });

    test('falls back to designations typed by hand', () {
      JournalTarget hand(String des, [String? sec]) => _target(
        id: 'manual-$des',
        designation: des,
        secondary: sec,
        messier: null,
      );
      expect(AchievementMatcher.messierNumber(hand('M 31')), 31);
      expect(AchievementMatcher.messierNumber(hand('m110')), 110);
      expect(AchievementMatcher.messierNumber(hand('M111')), isNull);
      expect(AchievementMatcher.messierNumber(hand('M0')), isNull);
      expect(AchievementMatcher.messierNumber(hand('Mars')), isNull);
      expect(AchievementMatcher.caldwellNumber(hand('C 109')), 109);
      expect(AchievementMatcher.caldwellNumber(hand('C110')), isNull);
      expect(AchievementMatcher.caldwellNumber(hand('C/2023 A3')), isNull);
      expect(AchievementMatcher.ngcNumber(hand('Sculptor', 'NGC 253')), 253);
      expect(AchievementMatcher.ngcNumber(hand('ngc891')), 891);
      expect(AchievementMatcher.ngcNumber(hand('IC 434')), isNull);
    });

    test('NGC ids with a component suffix are other objects', () {
      expect(
        AchievementMatcher.ngcNumber(
          _target(id: 'NGC5194A', designation: 'NGC 5194A', secondary: null),
        ),
        isNull,
      );
      expect(
        AchievementMatcher.ngcNumber(
          _target(id: 'NGC0040', designation: 'C2', secondary: 'NGC 40'),
        ),
        40,
      );
    });

    test('spectral classes only for OBAFGKM types', () {
      expect(
        AchievementMatcher.spectralClass(_star('a', 'K0III')),
        SpectralClass.k,
      );
      expect(
        AchievementMatcher.spectralClass(_star('b', 'O9.5V')),
        SpectralClass.o,
      );
      expect(AchievementMatcher.spectralClass(_star('c', 'C5II')), isNull);
      expect(AchievementMatcher.spectralClass(_star('d', 'sdB')), isNull);
      expect(AchievementMatcher.spectralClass(_star('e', 'DA2')), isNull);
      expect(AchievementMatcher.spectralClass(_star('f', '')), isNull);
      expect(AchievementMatcher.spectralClass(_target()), isNull);
    });

    test('solar entries by kind or by the Sun as target', () {
      expect(
        AchievementMatcher.isSolar(
          _entry('s', _taipei(2026, 6, 1, 10), target: _sun()),
        ),
        isTrue,
      );
      expect(
        AchievementMatcher.isSolar(
          _entry(
            's2',
            _taipei(2026, 6, 1, 10),
            target: _sun(kind: JournalObservationKind.night),
          ),
        ),
        isTrue,
      );
      expect(
        AchievementMatcher.isSolar(_entry('n', _taipei(2026, 6, 1))),
        isFalse,
      );
    });

    test('solar date has no 06:00 cut-off and uses the site zone', () {
      final JournalEntry early = _entry(
        'early',
        _taipei(2026, 6, 10, 5, 30),
        target: _sun(),
      );
      expect(early.observingDate, const LocalDate(2026, 6, 9));
      expect(AchievementMatcher.solarDate(early), const LocalDate(2026, 6, 10));

      // Unknown zone: mean solar time from longitude (121.5° E ≈ +8 h 06 min).
      final JournalEntry unknown = _entry(
        'unknown',
        DateTime.utc(2026, 6, 9, 16),
        target: _sun(),
        site: _site(tz: 'Nowhere/Unknown', lon: 121.5),
      );
      expect(
        AchievementMatcher.solarDate(unknown),
        const LocalDate(2026, 6, 10),
      );
      final JournalEntry west = _entry(
        'west',
        DateTime.utc(2026, 6, 10, 3),
        target: _sun(),
        site: _site(tz: 'Nowhere/Unknown', lon: -120),
      );
      expect(AchievementMatcher.solarDate(west), const LocalDate(2026, 6, 9));
    });
  });

  group('AchievementReport', () {
    test('empty journal', () {
      final AchievementReport r = AchievementReport.compute(
        const <JournalEntry>[],
        today: const LocalDate(2026, 6, 1),
      );
      expect(r.messier.total, 110);
      expect(r.caldwell.total, 109);
      expect(r.herschel400.total, 400);
      expect(r.spectralClasses.total, 7);
      for (final CollectionProgress c in r.collections) {
        expect(c.observedCount, 0);
        expect(c.fraction, 0);
        expect(c.isComplete, isFalse);
        expect(c.completedOn, isNull);
        expect(c.missing, hasLength(c.total));
        expect(c.recentlyObserved, isEmpty);
      }
      expect(r.solarStreak.totalDays, 0);
      expect(r.solarStreak.longestDays, 0);
      expect(r.solarStreak.currentDays, 0);
      expect(r.solarStreak.nextMilestone, 3);
      expect(r.messier.items.first.key, 'M1');
      expect(r.messier.items.last.key, 'M110');
      expect(
        r.spectralClasses.items.map((AchievementItem i) => i.key).join(),
        'OBAFGKM',
      );
    });

    test('repeat observations count once but are tallied', () {
      final List<JournalEntry> entries = <JournalEntry>[
        _entry('c', _taipei(2026, 1, 20)),
        _entry('a', _taipei(2026, 1, 10)),
        _entry('b', _taipei(2026, 1, 10, 23)),
      ];
      final AchievementReport r = AchievementReport.compute(entries);
      expect(r.messier.observedCount, 1);
      final AchievementItem m42 = r.messier.item('M42')!;
      expect(m42.observationCount, 3);
      expect(m42.firstEntryId, 'a');
      expect(m42.firstObservedAtUtc, _taipei(2026, 1, 10));
      expect(m42.firstObservingDate, const LocalDate(2026, 1, 10));
      expect(r.messier.missing, hasLength(109));
      expect(r.messier.fraction, closeTo(1 / 110, 1e-12));

      final AchievementReport reversed = AchievementReport.compute(
        entries.reversed,
      );
      expect(reversed.messier.item('M42')!.firstEntryId, 'a');
    });

    test('simultaneous first observations break ties by entry id', () {
      final DateTime t = _taipei(2026, 2, 1);
      final AchievementReport r = AchievementReport.compute(<JournalEntry>[
        _entry('z', t),
        _entry('k', t),
      ]);
      expect(r.messier.item('M42')!.firstEntryId, 'k');
    });

    test('duplicate ids count once and the last copy wins', () {
      final AchievementReport r = AchievementReport.compute(<JournalEntry>[
        _entry('same', _taipei(2026, 1, 10)),
        _entry('same', _taipei(2026, 1, 10)),
        _entry('edited', _taipei(2026, 1, 11)),
        _entry('edited', _taipei(2026, 1, 11), target: _messier(31)),
      ]);
      expect(r.messier.item('M42')!.observationCount, 1);
      expect(r.messier.item('M31')!.observationCount, 1);
      expect(r.messier.observedCount, 2);
    });

    test('completing the Messier list records when it happened', () {
      final List<JournalEntry> entries = <JournalEntry>[
        for (int n = 1; n <= 110; n++)
          _entry(
            'm$n',
            DateTime.utc(2026, 3).add(Duration(hours: n * 7)),
            target: _messier(n),
          ),
      ];
      final CollectionProgress before = AchievementReport.compute(
        entries.take(109),
      ).messier;
      expect(before.isComplete, isFalse);
      expect(before.missing.single.key, 'M110');
      expect(before.completedOn, isNull);

      final CollectionProgress done = AchievementReport.compute(entries)
          .messier;
      expect(done.isComplete, isTrue);
      expect(done.fraction, 1);
      expect(done.missing, isEmpty);
      expect(done.completingItem!.key, 'M110');
      expect(done.completedOn, entries.last.observingDate);
      expect(done.recentlyObserved.first.key, 'M110');
      expect(done.recentlyObserved.last.key, 'M1');
    });

    test('one object can count for Caldwell and Herschel 400 at once', () {
      final AchievementReport r = AchievementReport.compute(<JournalEntry>[
        _entry(
          'dc',
          _taipei(2026, 11, 1),
          target: _target(
            id: 'NGC0869',
            designation: 'C14',
            secondary: 'NGC 869',
            category: TargetCategory.cluster,
            messier: null,
            caldwell: 14,
          ),
        ),
        _entry(
          'm76',
          _taipei(2026, 11, 1, 22),
          target: _target(
            id: 'NGC0651',
            designation: 'M76',
            secondary: 'NGC 651',
            messier: 76,
          ),
        ),
        _entry(
          'm102',
          _taipei(2026, 5, 1, 22),
          target: _target(
            id: 'NGC5866',
            designation: 'M102',
            secondary: 'NGC 5866',
            category: TargetCategory.galaxy,
            messier: 102,
          ),
        ),
      ]);
      expect(r.caldwell.item('C14')!.isObserved, isTrue);
      expect(r.caldwell.observedCount, 1);
      expect(r.herschel400.item('NGC 869')!.isObserved, isTrue);
      expect(r.herschel400.item('NGC 650/651')!.firstEntryId, 'm76');
      expect(r.herschel400.item('NGC 5866')!.isObserved, isTrue);
      expect(r.herschel400.observedCount, 3);
      expect(r.messier.observedCount, 2);
    });

    test('catalogue duplicates count for their Herschel rows', () {
      JournalTarget ngc(int n) => _target(
        id: 'NGC${n.toString().padLeft(4, '0')}',
        designation: 'NGC $n',
        secondary: null,
        category: TargetCategory.cluster,
        messier: null,
      );
      final CollectionProgress h = AchievementReport.compute(<JournalEntry>[
        _entry('rosette', _taipei(2026, 1, 5), target: ngc(2239)),
        _entry('vul', _taipei(2026, 8, 5), target: ngc(6882)),
      ]).herschel400;
      expect(h.item('NGC 2244')!.firstEntryId, 'rosette');
      expect(h.item('NGC 6882')!.firstEntryId, 'vul');
      expect(h.item('NGC 6885')!.firstEntryId, 'vul');
      expect(h.observedCount, 3);
    });

    test('spectral class collection', () {
      const Map<String, String> stars = <String, String>{
        'zeta Pup': 'O4I',
        'Rigel': 'B8Ia',
        'Vega': 'A0V',
        'Procyon': 'F5IV-V',
        'Capella': 'G3III',
        'Arcturus': 'K1.5III',
        'Y CVn': 'C5II',
        'WR 140': 'WC7',
      };
      final List<JournalEntry> entries = <JournalEntry>[
        for (final MapEntry<String, String> s in stars.entries)
          _entry(s.key, _taipei(2026, 4, 1), target: _star(s.key, s.value)),
      ];
      final CollectionProgress partial = AchievementReport.compute(entries)
          .spectralClasses;
      expect(partial.observedCount, 6);
      expect(partial.missing.single.key, 'M');

      final CollectionProgress full = AchievementReport.compute(<JournalEntry>[
        ...entries,
        _entry(
          'Betelgeuse',
          _taipei(2026, 4, 2),
          target: _star('Betelgeuse', 'M1-M2Ia-Iab'),
        ),
      ]).spectralClasses;
      expect(full.isComplete, isTrue);
      expect(full.completedOn, const LocalDate(2026, 4, 2));
    });

    test('recomputes after a journal entry is deleted', () async {
      final MemoryJournalStore store = MemoryJournalStore(<JournalEntry>[
        _entry('a', _taipei(2026, 1, 10)),
        _entry('b', _taipei(2026, 1, 11), target: _messier(31)),
      ]);
      AchievementReport r = AchievementReport.compute(await store.query());
      expect(r.messier.observedCount, 2);
      await store.delete('b');
      r = AchievementReport.compute(await store.query());
      expect(r.messier.observedCount, 1);
      expect(r.messier.item('M31')!.isObserved, isFalse);
    });
  });

  group('SolarStreak', () {
    JournalEntry solar(String id, int m, int d, [int h = 10]) =>
        _entry(id, _taipei(2026, m, d, h), target: _sun());

    test('longest and current runs', () {
      final List<JournalEntry> entries = <JournalEntry>[
        solar('1', 6, 1),
        solar('2', 6, 2),
        solar('2b', 6, 2, 15),
        solar('3', 6, 3),
        solar('5', 6, 5),
        solar('6', 6, 6),
        _entry('night', _taipei(2026, 6, 4)),
      ];
      AchievementReport at(LocalDate today) =>
          AchievementReport.compute(entries, today: today);

      final SolarStreak s = at(const LocalDate(2026, 6, 6)).solarStreak;
      expect(s.totalDays, 5);
      expect(s.longestDays, 3);
      expect(s.longestStart, const LocalDate(2026, 6, 1));
      expect(s.longestEnd, const LocalDate(2026, 6, 3));
      expect(s.lastDay, const LocalDate(2026, 6, 6));
      expect(s.currentDays, 2);
      expect(s.reachedMilestones, <int>[3]);
      expect(s.nextMilestone, 7);

      expect(at(const LocalDate(2026, 6, 7)).solarStreak.currentDays, 2);
      expect(at(const LocalDate(2026, 6, 8)).solarStreak.currentDays, 0);
      expect(AchievementReport.compute(entries).solarStreak.currentDays, 0);
    });

    test('runs across month and year boundaries', () {
      final SolarStreak s = SolarStreak.fromDays(<LocalDate>[
        const LocalDate(2026, 12, 29),
        const LocalDate(2026, 12, 30),
        const LocalDate(2026, 12, 31),
        const LocalDate(2027, 1, 1),
        const LocalDate(2027, 1, 2),
        const LocalDate(2027, 1, 3),
        const LocalDate(2027, 1, 4),
        const LocalDate(2027, 1, 4),
      ], today: const LocalDate(2027, 1, 4));
      expect(s.totalDays, 7);
      expect(s.longestDays, 7);
      expect(s.longestStart, const LocalDate(2026, 12, 29));
      expect(s.longestEnd, const LocalDate(2027, 1, 4));
      expect(s.currentDays, 7);
      expect(s.reachedMilestones, <int>[3, 7]);
      expect(s.nextMilestone, 14);

      final SolarStreak leap = SolarStreak.fromDays(<LocalDate>[
        const LocalDate(2028, 2, 28),
        const LocalDate(2028, 2, 29),
        const LocalDate(2028, 3, 1),
      ]);
      expect(leap.longestDays, 3);
    });

    test('equal runs keep the earlier one; a single day is a run of one', () {
      final SolarStreak s = SolarStreak.fromDays(<LocalDate>[
        const LocalDate(2026, 7, 10),
        const LocalDate(2026, 7, 11),
        const LocalDate(2026, 7, 1),
        const LocalDate(2026, 7, 2),
      ]);
      expect(s.longestDays, 2);
      expect(s.longestStart, const LocalDate(2026, 7, 1));

      final SolarStreak one = SolarStreak.fromDays(<LocalDate>[
        const LocalDate(2026, 7, 1),
      ], today: const LocalDate(2026, 7, 1));
      expect(one.longestDays, 1);
      expect(one.currentDays, 1);
      expect(one.reachedMilestones, isEmpty);
    });

    test('30 days reaches every milestone', () {
      final SolarStreak s = SolarStreak.fromDays(<LocalDate>[
        for (int i = 0; i < 30; i++) const LocalDate(2026, 8, 1).addDays(i),
      ]);
      expect(s.reachedMilestones, SolarStreak.milestones);
      expect(s.nextMilestone, isNull);
    });

    test('an early-morning look at the Sun keeps the streak going', () {
      final SolarStreak s = AchievementReport.compute(<JournalEntry>[
        solar('a', 6, 9, 16),
        solar('b', 6, 10, 5),
      ]).solarStreak;
      expect(s.longestDays, 2);
    });
  });

  group('JournalStatistics', () {
    test('empty journal', () {
      final JournalStatistics s = JournalStatistics.compute(
        const <JournalEntry>[],
      );
      expect(s.isEmpty, isTrue);
      expect(s.totalEntries, 0);
      expect(s.firstNight, isNull);
      expect(s.averageSeeing, isNull);
      expect(s.mostObserved, isEmpty);
      expect(s.longestNightStreak, 0);
    });

    test('rejects a negative top-target limit', () {
      expect(
        () => JournalStatistics.compute(const <JournalEntry>[], topTargets: -1),
        throwsArgumentError,
      );
    });

    test('counts nights, targets, sites, kinds and months', () {
      final JournalSiteSnapshot hehuan = _site(
        siteId: 'site-hehuan',
        name: 'Hehuanshan',
        lat: 24.142,
        lon: 121.275,
      );
      final JournalSiteSnapshot unsaved = _site(siteId: null, name: 'Beach');
      final List<JournalEntry> entries = <JournalEntry>[
        // Night of 2026-01-10: M42 twice (the second after midnight).
        _entry(
          'a',
          _taipei(2026, 1, 10),
          seeing: 4,
          transparency: 3,
          sky: 20.5,
        ),
        _entry('b', _taipei(2026, 1, 11, 2), seeing: 2, sky: 21.8),
        // 2026-01-11: M31 at Hehuanshan with a photo.
        _entry(
          'c',
          _taipei(2026, 1, 11, 20),
          target: _messier(31),
          site: hehuan,
          sky: 21.8,
          attachments: <JournalAttachment>[
            JournalAttachment(
              id: 'p1',
              kind: JournalAttachmentKind.photo,
              localPath: 'journal_media/p1.jpg',
            ),
          ],
        ),
        // 2026-01-12: Vega.
        _entry(
          'd',
          _taipei(2026, 1, 12, 20),
          target: _star('Vega', 'A0V'),
          site: unsaved,
        ),
        // 2026-02-03: M42 again, and the Sun in daytime.
        _entry('e', _taipei(2026, 2, 3, 22), transparency: 5),
        _entry('f', _taipei(2026, 2, 3, 10), target: _sun()),
        _entry('f', _taipei(2026, 2, 3, 10), target: _sun()),
      ];
      final JournalStatistics s = JournalStatistics.compute(entries.reversed);

      expect(s.totalEntries, 6);
      expect(s.distinctTargets, 4);
      expect(s.observingNights, 4);
      expect(s.distinctSites, 3);
      expect(s.entriesWithPhotos, 1);
      expect(s.longestNightStreak, 3);
      expect(s.firstNight, const LocalDate(2026, 1, 10));
      expect(s.lastNight, const LocalDate(2026, 2, 3));
      expect(s.averageSeeing, 3);
      expect(s.averageTransparency, 4);
      expect(s.darkestSkyMpsas, 21.8);
      expect(s.darkestSkyEntryId, 'b', reason: 'earliest of the tie');
      expect(s.targetsByCategory, <TargetCategory?, int>{
        TargetCategory.nebula: 2,
        TargetCategory.star: 1,
        TargetCategory.planet: 1,
      });
      expect(s.entriesByKind, <JournalObservationKind, int>{
        JournalObservationKind.night: 5,
        JournalObservationKind.solar: 1,
      });
      expect(s.monthly, hasLength(2));
      expect(s.monthly[0].year, 2026);
      expect(s.monthly[0].month, 1);
      expect(s.monthly[0].entries, 4);
      expect(s.monthly[0].nights, 3);
      expect(s.monthly[1].month, 2);
      expect(s.monthly[1].entries, 2);
      expect(s.monthly[1].nights, 1);

      final TargetCount top = s.mostObserved.first;
      expect(top.target.id, 'NGC1976');
      expect(top.entries, 3);
      expect(top.nights, 2);
      expect(top.firstObservedAtUtc, _taipei(2026, 1, 10));
      expect(top.lastObservedAtUtc, _taipei(2026, 2, 3, 22));
      // The rest tie on one night and one entry: earliest first.
      expect(
        s.mostObserved.skip(1).map((TargetCount t) => t.target.id).toList(),
        <String>['M31-id', 'Vega', 'body:sun'],
      );
      expect(
        JournalStatistics.compute(entries, topTargets: 2).mostObserved,
        hasLength(2),
      );
    });

    test('months roll over the year boundary in order', () {
      final JournalStatistics s = JournalStatistics.compute(<JournalEntry>[
        _entry('jan', _taipei(2027, 1, 1, 2)),
        _entry('dec', _taipei(2026, 12, 15)),
        _entry('jan2', _taipei(2027, 1, 2)),
      ]);
      expect(
        s.monthly.map((MonthlyCount m) => '${m.year}-${m.month}').toList(),
        <String>['2026-12', '2027-1'],
      );
      expect(s.monthly.first.entries, 2, reason: '01:00 on Jan 1 is Dec 31');
    });

    test(
      'solar entries do not count toward observing nights or night streak',
      () {
        // Night entries on Dec 16, 17, 19; daytime solar entries on Dec 18, 20.
        final JournalStatistics s = JournalStatistics.compute(<JournalEntry>[
          _entry('n1', _taipei(2026, 12, 16)),
          _entry('n2', _taipei(2026, 12, 17)),
          _entry('s1', _taipei(2026, 12, 18, 10), target: _sun()),
          _entry('n3', _taipei(2026, 12, 19)),
          _entry('s2', _taipei(2026, 12, 20, 10), target: _sun()),
        ]);
        expect(s.totalEntries, 5);
        expect(s.observingNights, 3);
        expect(s.longestNightStreak, 2);
        expect(s.monthly.single.entries, 5);
        expect(s.monthly.single.nights, 3);
        expect(s.firstNight, const LocalDate(2026, 12, 16));
        expect(s.lastNight, const LocalDate(2026, 12, 20));

        // Solar-only journal still computes span without throwing.
        final JournalStatistics solarOnly = JournalStatistics.compute(
          <JournalEntry>[
            _entry('s', _taipei(2026, 12, 18, 10), target: _sun()),
          ],
        );
        expect(solarOnly.observingNights, 0);
        expect(solarOnly.longestNightStreak, 0);
        expect(solarOnly.monthly.single.entries, 1);
        expect(solarOnly.monthly.single.nights, 0);
        expect(solarOnly.firstNight, const LocalDate(2026, 12, 18));
        expect(solarOnly.lastNight, const LocalDate(2026, 12, 18));
      },
    );
  });
}
