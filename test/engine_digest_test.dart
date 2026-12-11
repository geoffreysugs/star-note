import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../integration_test/engine_digest.dart';
import '../integration_test/engine_digest_golden.dart';

/// Regenerates the golden instead of checking it.
const bool _update = bool.fromEnvironment('UPDATE_DIGEST');

void main() {
  test('host build matches the cross-platform engine digest', () {
    final List<DigestEntry> digest = computeEngineDigest();
    if (_update) {
      File('integration_test/engine_digest_golden.dart')
          .writeAsStringSync(engineDigestGoldenSource(digest));
      markTestSkipped('golden rewritten (${digest.length} entries)');
      return;
    }
    expect(digest.length, greaterThan(500));
    expect(compareEngineDigest(digest, engineDigestGolden), isEmpty);
  });

  test('comparison flags drift, missing events and unknown keys', () {
    final List<DigestEntry> digest = <DigestEntry>[
      (key: 'a', kind: DigestKind.angle, value: 10.0000005),
      (key: 'b', kind: DigestKind.time, value: 100),
      (key: 'c', kind: DigestKind.time, value: null),
    ];
    expect(
      compareEngineDigest(digest, <String, double?>{
        'a': 10,
        'b': 100.5,
        'c': null,
      }),
      isEmpty,
    );
    final List<String> problems = compareEngineDigest(digest, <String, double?>{
      'a': 10.00001,
      'b': null,
      'd': 1,
    });
    expect(problems, hasLength(4)); // a drift, b null, c unknown, d missing.
  });
}
