import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/content/tutorial.dart';

/// The solar safety guide is the prerequisite every solar tutorial links to
/// (CLAUDE.md rule 13). The generic format checks cannot tell whether an edit
/// quietly dropped a warning, so the points that prevent eye injury are pinned
/// here in both languages. Rewording is fine; removing one of these is not.
void main() {
  late TutorialIndex index;

  setUpAll(() {
    index = TutorialIndex.parse(
      File('$tutorialsRoot/index.json').readAsStringSync(),
    );
  });

  test(
    'the guide ships as a beginner safety tutorial with no prerequisites',
    () {
      final TutorialEntry guide = index.tutorials.firstWhere(
        (TutorialEntry t) => t.id == solarSafetyId,
      );
      expect(guide.category, TutorialCategory.safety);
      expect(guide.solar, isTrue);
      expect(guide.level, TutorialLevel.beginner);
      expect(guide.requires, isEmpty);
    },
  );

  // Each entry: what the point protects against, then a phrase that must
  // appear in zh_TW and in en.
  const Map<String, (String, String)> mustSay = <String, (String, String)>{
    'visual filters are ND 5.0': ('目視只能用 ND 5.0', 'only ND 5.0'),
    'ND 3.8 film is camera-only': ('ND 3.8', 'ND 3.8'),
    'filter goes on the front': ('物鏡端', 'objective end'),
    'eyepiece filters are banned': ('目鏡端太陽濾鏡', 'Eyepiece solar filters'),
    'eclipse glasses are not optics filters': (
      '不能放在望遠鏡、雙筒或相機前面',
      'Never put them in front of a telescope',
    ),
    'inspect for pinholes': ('針孔', 'pinholes'),
    'damaged filters are replaced': ('**換新**', '**replace it**'),
    'cap the finder': ('尋星鏡', 'finder'),
    'children are supervised': ('一定有大人全程在旁邊', 'an adult stays beside it'),
    'never leave it unattended': ('無人看管', 'unattended'),
    'see a doctor after exposure': ('眼科醫師', 'eye doctor'),
  };

  for (final ContentLang lang in ContentLang.values) {
    test('${lang.code} keeps every critical warning', () {
      final String text = File('$tutorialsRoot/$solarSafetyId/${lang.code}.md')
          .readAsStringSync();
      final List<String> missing = <String>[
        for (final MapEntry<String, (String, String)> e in mustSay.entries)
          if (!text.contains(lang == ContentLang.en ? e.value.$2 : e.value.$1))
            e.key,
      ];
      expect(missing, isEmpty, reason: 'warnings removed from ${lang.code}');
    });
  }

  // `requires` only lists the guide in the catalogue; readers who jump
  // straight to a section about the Sun must still meet the link in the text
  // (CONTENT_GUIDE §5).
  test('every other solar tutorial links the guide in both languages', () {
    final List<String> missing = <String>[
      for (final TutorialEntry t in index.tutorials)
        if (t.solar && t.id != solarSafetyId)
          for (final ContentLang lang in ContentLang.values)
            if (!File('$tutorialsRoot/${t.id}/${lang.code}.md')
                .readAsStringSync()
                .contains('(tutorial:$solarSafetyId)'))
              '${t.id}/${lang.code}.md',
    ];
    expect(missing, isEmpty);
  });
}
