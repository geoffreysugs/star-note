import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/content/target_notes.dart';
import 'package:star_note/core/content/tutorial.dart';
import 'package:star_note/core/spectrum/spectral_catalog.dart';
import 'package:star_note/core/spectrum/spectral_lines.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<String> readFile(String path) => File(path).readAsString();

  group('bundled assets/data/target_notes.json', () {
    late TargetNotesLibrary library;
    late Map<int, String> dsoMessierToId;
    late Set<String> dsoIds;
    late Set<String> starIds;
    late Map<String, String> starSpectralTypes;

    setUpAll(() async {
      library = await TargetNotesLibrary.load(readFile);

      final Map<String, Object?> dsoRoot = jsonDecode(
        await File('assets/data/dso.json').readAsString(),
      ) as Map<String, Object?>;
      final List<Object?> objects = dsoRoot['objects']! as List<Object?>;
      dsoMessierToId = <int, String>{};
      dsoIds = <String>{};
      for (final Object? item in objects) {
        final Map<String, Object?> obj = item! as Map<String, Object?>;
        final String id = obj['id']! as String;
        dsoIds.add(id);
        final Object? m = obj['m'];
        if (m is int) {
          dsoMessierToId[m] = id;
        }
      }

      final Map<String, Object?> starsRoot = jsonDecode(
        await File('assets/data/stars.json').readAsString(),
      ) as Map<String, Object?>;
      final List<Object?> stars = starsRoot['objects']! as List<Object?>;
      starIds = <String>{
        for (final SpectralTargetSpec s in SpectralCatalog.specialStars) s.id,
      };
      starSpectralTypes = <String, String>{};
      for (final Object? item in stars) {
        final Map<String, Object?> obj = item! as Map<String, Object?>;
        final String id = 'HYG${obj['id']}';
        starIds.add(id);
        final Object? sp = obj['sp'];
        if (sp is String && sp.isNotEmpty) {
          starSpectralTypes[id] = sp;
        }
      }
    });

    test('contains all 110 Messier entries, all curated special stars, and passes completeness & tone checks', () {
      expect(library.formatVersion, targetNotesFormatVersion);
      expect(library.byKind(TargetNoteKind.messier), hasLength(110));
      expect(
        library.byKind(TargetNoteKind.spectral).length,
        greaterThanOrEqualTo(75),
      );

      final List<String> problems = validateTargetNotes(
        library,
        knownCatalogIds: dsoIds,
        knownSpectralIds: starIds,
        requiredIds: <String>{
          for (final SpectralTargetSpec s in SpectralCatalog.specialStars) s.id,
        },
      );
      expect(problems, isEmpty);
    });

    test(
      'covers every non-Messier Caldwell object and bright NGC/IC targets',
      () async {
        final Map<String, Object?> dsoRoot = jsonDecode(
          await File('assets/data/dso.json').readAsString(),
        ) as Map<String, Object?>;
        final Map<String, int> caldwell = <String, int>{
          for (final Object? item in dsoRoot['objects']! as List<Object?>)
            if (item case {'id': final String id, 'c': final int c}
                when !item.containsKey('m'))
              id: c,
        };
        expect(caldwell, hasLength(109));

        for (final MapEntry<String, int> e in caldwell.entries) {
          final TargetNote? note = library.lookup(
            id: e.key,
            designation: 'C${e.value}',
          );
          expect(note?.id, e.key, reason: 'missing note for C${e.value}');
          expect(library.byId('C${e.value}'), same(note));
        }
        for (final String id in <String>[
          'NGC0884',
          'NGC1499',
          'NGC1981',
          'NGC2264',
          'NGC6633',
          'IC4665',
          'IC4756',
          'NGC0292',
          'ESO056-115',
        ]) {
          expect(library.byId(id)?.kind, TargetNoteKind.dso, reason: id);
        }
        for (final TargetNote note in library.byKind(TargetNoteKind.dso)) {
          expect(dsoIds, contains(note.id));
        }
      },
    );

    test('covers all 7 OBAFGKM spectral classes with multiple representative stars and resolves aliases', () {
      final Map<SpectralClass, int> classCounts = <SpectralClass, int>{
        for (final SpectralClass c in SpectralClass.values) c: 0,
      };
      for (final TargetNote note in library.byKind(TargetNoteKind.spectral)) {
        final String? sp = starSpectralTypes[note.id];
        final SpectralClass? cls = SpectralTypeParser.primaryClass(sp);
        if (cls != null) {
          classCounts[cls] = classCounts[cls]! + 1;
        }
      }
      for (final SpectralClass c in SpectralClass.values) {
        expect(
          classCounts[c],
          greaterThanOrEqualTo(5),
          reason: 'expected >= 5 representative notes for MK class ${c.letter}',
        );
      }

      // Spot-check lookups by HYG id, Bayer designation, and proper name.
      expect(library.byId('Vega')?.id, 'HYG90979');
      expect(library.byId('α Lyr')?.id, 'HYG90979');
      expect(library.byId('P Cyg')?.id, 'HYG99723');
      expect(library.byId('γ Cas')?.id, 'HYG4417');
      expect(library.byId('La Superba')?.id, 'HYG62030');
      expect(library.byId('WR 140')?.id, 'WR140');
      expect(library.byId('Betelgeuse')?.id, 'HYG27919');
      expect(library.byId('HYG118360')?.id, 'HYG24549');
    });

    test('every Messier catalogId matches assets/data/dso.json exactly', () {
      expect(dsoMessierToId, hasLength(110));
      for (int m = 1; m <= 110; m++) {
        final TargetNote? note = library.byMessier(m);
        expect(note, isNotNull, reason: 'missing M$m');
        expect(note!.id, 'M$m');
        expect(
          note.catalogId,
          dsoMessierToId[m],
          reason: 'M$m catalogId mismatch against dso.json',
        );
      }
    });

    test('supports normalized lookups by Messier number, designation, and catalogId', () {
      final TargetNote? m42 = library.byMessier(42);
      expect(m42, isNotNull);
      expect(library.byId('M42'), same(m42));
      expect(library.byId('m 42'), same(m42));
      expect(library.byId('NGC1976'), same(m42));
      expect(library.byId('NGC 1976'), same(m42));

      expect(library.byId('M040'), same(library.byMessier(40)));
      expect(library.byId('Mel022'), same(library.byMessier(45)));
      expect(library.byId('IC4715'), same(library.byMessier(24)));
      expect(library.byId('IC4725'), same(library.byMessier(25)));
      expect(library.byId('NGC5866'), same(library.byMessier(102)));

      expect(
        library.lookup(id: 'NGC0224', designation: 'M31', messierNumber: 31),
        same(library.byMessier(31)),
      );
      expect(library.lookup(id: 'NGC0224'), same(library.byMessier(31)));
      expect(library.lookup(designation: 'M 31'), same(library.byMessier(31)));
      expect(library.lookup(id: 'NGC99999'), isNull);
    });

    test(
      'copyFor returns distinct bilingual and depth-appropriate content',
      () {
        final TargetNote m31 = library.byMessier(31)!;
        final TargetNoteCopy begZh = m31.copyFor(
          lang: ContentLang.zhTW,
          depth: TargetNoteDepth.beginner,
        );
        final TargetNoteCopy advZh = m31.copyFor(
          lang: ContentLang.zhTW,
          depth: TargetNoteDepth.advanced,
        );
        final TargetNoteCopy begEn = m31.copyFor(
          lang: ContentLang.en,
          depth: TargetNoteDepth.beginner,
        );
        final TargetNoteCopy advEn = m31.copyFor(
          lang: ContentLang.en,
          depth: TargetNoteDepth.advanced,
        );

        expect(begZh.summary, isNot(advZh.summary));
        expect(begZh.observing, isNot(advZh.observing));
        expect(begEn.summary, isNot(advEn.summary));
        expect(begEn.observing, isNot(advEn.observing));
      },
    );

    test(
      'pubspec.yaml declares target_notes.json and rootBundle serves it',
      () async {
        final String pubspec = File('pubspec.yaml').readAsStringSync();
        expect(pubspec.contains('    - $targetNotesAssetPath'), isTrue);

        final TargetNotesLibrary bundled = await TargetNotesLibrary.load(
          rootBundle.loadString,
        );
        expect(bundled.notes.length, library.notes.length);
        expect(bundled.byMessier(1)?.catalogId, 'NGC1952');
        expect(bundled.byMessier(110)?.catalogId, 'NGC0205');
      },
    );
  });

  group('TargetNotesLibrary.parse strictness', () {
    String validJson({
      int formatVersion = targetNotesFormatVersion,
      String updated = '2026-12-14',
      List<Map<String, Object?>>? notes,
    }) => jsonEncode(<String, Object?>{
      'formatVersion': formatVersion,
      'updated': updated,
      'notes':
          notes ??
          <Map<String, Object?>>[
            <String, Object?>{
              'id': 'M1',
              'catalogId': 'NGC1952',
              'kind': 'messier',
              'messier': 1,
              'beginner': <String, Object?>{
                'zh_TW': <String, Object?>{
                  'summary': '金牛座的超新星殘骸，由歷史紀錄超新星爆發遺留至今。',
                  'observing': '雙筒或小口徑望遠鏡中像一團柔和的橢圓霧斑。',
                },
                'en': <String, Object?>{
                  'summary': 'A supernova remnant in Taurus left by a historical explosion.',
                  'observing': 'Shows as a soft oval smudge in binoculars or a small scope.',
                },
              },
              'advanced': <String, Object?>{
                'zh_TW': <String, Object?>{
                  'summary': 'SN 1054 脈衝星風雲，中央由毫秒脈衝星驅動同步輻射。',
                  'observing': '中大口徑搭配 UHC 或 O III 濾鏡可突顯外層絲狀體。',
                },
                'en': <String, Object?>{
                  'summary': 'Pulsar wind nebula from SN 1054 driven by a central pulsar.',
                  'observing': 'Medium-to-large apertures with UHC or O III filters highlight outer filaments.',
                },
              },
            },
          ],
    });

    test('rejects invalid JSON and wrong formatVersion', () {
      expect(
        () => TargetNotesLibrary.parse('{broken'),
        throwsA(isA<TargetNoteFormatException>()),
      );
      expect(
        () => TargetNotesLibrary.parse(validJson(formatVersion: 99)),
        throwsA(isA<TargetNoteFormatException>()),
      );
    });

    test('rejects bad date format and unknown root or entry keys', () {
      expect(
        () => TargetNotesLibrary.parse(validJson(updated: '2026/12/14')),
        throwsA(isA<TargetNoteFormatException>()),
      );

      final Map<String, Object?> badRoot =
          jsonDecode(validJson()) as Map<String, Object?>;
      badRoot['extra'] = true;
      expect(
        () => TargetNotesLibrary.parse(jsonEncode(badRoot)),
        throwsA(isA<TargetNoteFormatException>()),
      );

      final Map<String, Object?> badNoteRoot =
          jsonDecode(validJson()) as Map<String, Object?>;
      final List<Object?> list = badNoteRoot['notes']! as List<Object?>;
      (list.first! as Map<String, Object?>)['typo'] = 1;
      expect(
        () => TargetNotesLibrary.parse(jsonEncode(badNoteRoot)),
        throwsA(isA<TargetNoteFormatException>()),
      );
    });

    test('rejects unknown kind and missing language block', () {
      final Map<String, Object?> root =
          jsonDecode(validJson()) as Map<String, Object?>;
      final Map<String, Object?> note =
          (root['notes']! as List<Object?>).first! as Map<String, Object?>;
      note['kind'] = 'planet';
      expect(
        () => TargetNotesLibrary.parse(jsonEncode(root)),
        throwsA(isA<TargetNoteFormatException>()),
      );

      note['kind'] = 'messier';
      (note['beginner']! as Map<String, Object?>).remove('en');
      expect(
        () => TargetNotesLibrary.parse(jsonEncode(root)),
        throwsA(isA<TargetNoteFormatException>()),
      );
    });
  });

  group('validateTargetNotes rules', () {
    TargetNotesLibrary singleNote({
      String begZhSummary = '金牛座的超新星殘骸，由歷史紀錄超新星爆發遺留至今。',
      String begZhObserving = '雙筒或小口徑望遠鏡中像一團柔和的橢圓霧斑。',
      String begEnSummary =
          'A supernova remnant in Taurus left by a historical explosion.',
      String begEnObserving =
          'Shows as a soft oval smudge in binoculars or a small scope.',
      String advZhSummary = 'SN 1054 脈衝星風雲，中央由毫秒脈衝星驅動同步輻射。',
      String advZhObserving = '中大口徑搭配 UHC 或 O III 濾鏡可突顯外層絲狀體。',
      String advEnSummary =
          'Pulsar wind nebula from SN 1054 driven by a central pulsar.',
      String advEnObserving = 'Medium-to-large apertures with UHC or O III filters highlight outer filaments.',
      String catalogId = 'NGC1952',
    }) {
      final String raw = jsonEncode(<String, Object?>{
        'formatVersion': targetNotesFormatVersion,
        'updated': '2026-12-14',
        'notes': <Map<String, Object?>>[
          <String, Object?>{
            'id': 'M1',
            'catalogId': catalogId,
            'kind': 'messier',
            'messier': 1,
            'beginner': <String, Object?>{
              'zh_TW': <String, Object?>{
                'summary': begZhSummary,
                'observing': begZhObserving,
              },
              'en': <String, Object?>{
                'summary': begEnSummary,
                'observing': begEnObserving,
              },
            },
            'advanced': <String, Object?>{
              'zh_TW': <String, Object?>{
                'summary': advZhSummary,
                'observing': advZhObserving,
              },
              'en': <String, Object?>{
                'summary': advEnSummary,
                'observing': advEnObserving,
              },
            },
          },
        ],
      });
      return TargetNotesLibrary.parse(raw);
    }

    test(
      'flags exclamation marks, emoji, hype words, and live clock times',
      () {
        final TargetNotesLibrary bad = singleNote(
          begZhSummary: '金牛座超新星殘骸，絕對不能錯過！✨',
          begZhObserving: '今晚 22:40 最適合觀測這團霧斑。',
          begEnSummary: 'A breathtaking supernova remnant in Taurus!',
          begEnObserving: 'Look for this oval smudge tonight around 21:30.',
        );
        final List<String> problems = validateTargetNotes(
          bad,
          requireAllMessier: false,
        );
        expect(problems.any((String p) => p.contains('exclamation')), isTrue);
        expect(problems.any((String p) => p.contains('emoji')), isTrue);
        expect(problems.any((String p) => p.contains('clock times')), isTrue);
        expect(problems.any((String p) => p.contains('今晚')), isTrue);
        expect(problems.any((String p) => p.contains('tonight')), isTrue);
        expect(problems.any((String p) => p.contains('breathtaking')), isTrue);
      },
    );

    test('flags hemisphere-dependent seasonal words in Chinese and English copy', () {
      final TargetNotesLibrary bad = singleNote(
        begZhSummary: '金牛座的超新星殘骸，是冬季夜空最常見的目標之一。',
        begZhObserving: '雙筒中可見柔和霧斑，適合夏日銀河之外的觀測。',
        begEnSummary:
            'A supernova remnant in Taurus seen best as a winter target.',
        begEnObserving:
            'Shows as a soft oval smudge during spring evenings in binoculars.',
      );
      final List<String> problems = validateTargetNotes(
        bad,
        requireAllMessier: false,
      );
      expect(problems.any((String p) => p.contains('冬季')), isTrue);
      expect(problems.any((String p) => p.contains('夏日')), isTrue);
      expect(problems.any((String p) => p.contains('winter')), isTrue);
      expect(problems.any((String p) => p.contains('spring')), isTrue);
    });

    test('flags identical beginner/advanced copy, wrong script, and unknown catalogId', () {
      const String sameZh = '金牛座的超新星殘骸，為重複文案驗證。';
      final TargetNotesLibrary bad = singleNote(
        begZhSummary: sameZh,
        advZhSummary: sameZh,
        begEnSummary: 'A supernova remnant 蟹狀星雲 in Taurus.',
        catalogId: 'NGC9999',
      );
      final List<String> problems = validateTargetNotes(
        bad,
        knownCatalogIds: const <String>{'NGC1952'},
        requireAllMessier: false,
      );
      expect(problems.any((String p) => p.contains('must differ')), isTrue);
      expect(
        problems.any((String p) => p.contains('must not contain Chinese')),
        isTrue,
      );
      expect(
        problems.any((String p) => p.contains('not found in catalogue')),
        isTrue,
      );
    });

    test('flags missing Messier entries by default', () {
      final TargetNotesLibrary onlyM1 = singleNote();
      final List<String> problems = validateTargetNotes(onlyM1);
      expect(problems, hasLength(109));
      expect(problems.first, 'missing Messier entry M2');
      expect(problems.last, 'missing Messier entry M110');
    });

    test(
      'supports spectral/dso entries with aliases and flags alias collisions',
      () {
        final String raw = jsonEncode(<String, Object?>{
          'formatVersion': targetNotesFormatVersion,
          'updated': '2026-12-14',
          'notes': <Map<String, Object?>>[
            <String, Object?>{
              'id': 'HYG91262',
              'aliases': <String>['Vega', 'α Lyr'],
              'kind': 'spectral',
              'beginner': <String, Object?>{
                'zh_TW': <String, Object?>{
                  'summary': '天琴座最亮的藍白色主序星，也是光譜觀測常用的 A0V 基準星。',
                  'observing': '透過入門透射光柵可清楚看見一系列深而寬的氫巴耳末吸收線。',
                },
                'en': <String, Object?>{
                  'summary': 'The brightest star in Lyra and a standard A0V reference for amateur spectroscopy.',
                  'observing': 'A starter transmission grating cleanly shows its deep, broad hydrogen Balmer absorption lines.',
                },
              },
              'advanced': <String, Object?>{
                'zh_TW': <String, Object?>{
                  'summary': '高速自轉的極向 A0Va 主序星，氫巴耳末線深銳且幾乎無金屬線干擾。',
                  'observing': '適合用來建立透射光柵與狹縫光譜儀的波長校正及儀器響應曲線。',
                },
                'en': <String, Object?>{
                  'summary': 'A rapidly rotating pole-on A0Va star with deep hydrogen Balmer lines and minimal metallic blending.',
                  'observing': 'Well suited for wavelength calibration and instrument response correction with gratings or slit spectrographs.',
                },
              },
            },
            <String, Object?>{
              'id': 'HYG99999',
              'aliases': <String>['vega'],
              'kind': 'spectral',
              'beginner': <String, Object?>{
                'zh_TW': <String, Object?>{
                  'summary': '用來測試別名碰撞檢查的光譜目標條目。',
                  'observing': '這段文字用於驗證重複別名會被檢查程式標記出來。',
                },
                'en': <String, Object?>{
                  'summary': 'A synthetic spectral entry used to verify alias collision checks.',
                  'observing': 'This text confirms that colliding aliases are flagged during validation.',
                },
              },
              'advanced': <String, Object?>{
                'zh_TW': <String, Object?>{
                  'summary': '進階描述版本，用於確認別名正規化比對不分大小寫。',
                  'observing': '正規化鍵值應攔截不同條目間重複宣告的別名。',
                },
                'en': <String, Object?>{
                  'summary': 'Advanced description confirming case-insensitive alias normalization.',
                  'observing': 'Normalized lookup keys should reject colliding aliases across distinct entries.',
                },
              },
            },
          ],
        });
        final TargetNotesLibrary parsed = TargetNotesLibrary.parse(raw);
        expect(parsed.byId('vega')?.id, 'HYG91262');
        expect(parsed.byId('α Lyr')?.id, 'HYG91262');

        final List<String> problems = validateTargetNotes(
          parsed,
          requireAllMessier: false,
        );
        expect(problems.any((String p) => p.contains('collides with')), isTrue);
      },
    );
  });
}
