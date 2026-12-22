import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/content/glossary.dart';
import 'package:star_note/core/content/tutorial.dart';

String _json(List<Map<String, Object?>> terms, {int version = 1}) =>
    jsonEncode(<String, Object?>{'formatVersion': version, 'terms': terms});

Map<String, Object?> _term(
  String id, {
  List<String> related = const <String>[],
  String zh = '名詞',
}) => <String, Object?>{
  'id': id,
  'term': <String, String>{'zh_TW': zh, 'en': 'Word'},
  'definition': <String, String>{'zh_TW': '解釋', 'en': 'Meaning'},
  'related': related,
};

void main() {
  test('the bundled glossary parses and is searchable both ways', () {
    final Glossary g = Glossary.parse(File(glossaryPath).readAsStringSync());
    expect(g.terms.length, greaterThanOrEqualTo(30));
    final GlossaryTerm seeing = g.byId('seeing')!;
    expect(seeing.term.of(ContentLang.zhTW), '視寧度');
    expect(seeing.matches('SEEING'), isTrue);
    expect(seeing.matches('視寧'), isTrue);
    expect(seeing.matches('zzz'), isFalse);
  });

  test('rejects malformed files', () {
    final List<String> bad = <String>[
      'not json',
      _json(<Map<String, Object?>>[], version: 2),
      _json(<Map<String, Object?>>[_term('a'), _term('a')]),
      _json(<Map<String, Object?>>[_term('Bad Id')]),
      _json(<Map<String, Object?>>[
        _term('a', related: <String>['a']),
      ]),
      _json(<Map<String, Object?>>[
        _term('a', related: <String>['missing']),
      ]),
      _json(<Map<String, Object?>>[_term('a', zh: ' ')]),
      _json(<Map<String, Object?>>[
        <String, Object?>{..._term('a'), 'extra': 1},
      ]),
    ];
    for (final String source in bad) {
      expect(
        () => Glossary.parse(source),
        throwsFormatException,
        reason: source,
      );
    }
  });
}
