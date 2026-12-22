import 'dart:convert' show jsonDecode;
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart' show TtfParser;

bool _isCjkCodePoint(int cp) =>
    (cp >= 0x4E00 && cp <= 0x9FFF) || // CJK Unified Ideographs
    (cp >= 0x3400 && cp <= 0x4DBF) || // CJK Extension A
    (cp >= 0xF900 && cp <= 0xFAFF) || // CJK Compatibility Ideographs
    (cp >= 0x20000 && cp <= 0x2A6DF); // CJK Extension B

Set<int> _extractCjk(String text) => <int>{
  for (final int cp in text.runes)
    if (_isCjkCodePoint(cp)) cp,
};

Set<int> _collectCatalogChineseChars() {
  final Set<int> chars = <int>{};
  for (final String path in <String>[
    'assets/data/dso.json',
    'assets/data/stars.json',
  ]) {
    final Map<String, Object?> root =
        jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
    final List<Object?> objects = root['objects']! as List<Object?>;
    for (final Object? entry in objects) {
      final Map<String, Object?> rec = entry! as Map<String, Object?>;
      final Object? zh = rec['zh'];
      if (zh is String) {
        chars.addAll(_extractCjk(zh));
      }
      final Object? zhAlt = rec['zhAlt'];
      if (zhAlt is List<Object?>) {
        for (final Object? alt in zhAlt) {
          if (alt is String) {
            chars.addAll(_extractCjk(alt));
          }
        }
      }
    }
  }
  return chars;
}

Set<int> _collectArbExportAndTonightChars() {
  final Set<int> chars = <int>{};
  for (final String path in <String>[
    'lib/l10n/app_zh_TW.arb',
    'lib/l10n/app_zh.arb',
  ]) {
    final Map<String, Object?> arb =
        jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
    for (final MapEntry<String, Object?> entry in arb.entries) {
      if (entry.key.startsWith('@')) {
        continue;
      }
      if (!entry.key.startsWith('export') &&
          !entry.key.startsWith('tonight') &&
          !entry.key.startsWith('targetType')) {
        continue;
      }
      final Object? value = entry.value;
      if (value is String) {
        chars.addAll(_extractCjk(value));
      }
    }
  }
  return chars;
}

void main() {
  test('bundled NotoSerifTC PDF fonts cover all catalogue Chinese names and export/tonight ARB CJK glyphs', () {
    final Set<int> requiredChars = <int>{
      ..._collectCatalogChineseChars(),
      ..._collectArbExportAndTonightChars(),
    };
    // Sanity check: M45 昴宿星團 ('昴') must be part of the checked set.
    expect(requiredChars, contains('昴'.runes.first));
    expect(requiredChars.length, greaterThan(100));

    for (final String fontPath in <String>[
      'assets/fonts/NotoSerifTC-Medium.ttf',
      'assets/fonts/NotoSerifTC-SemiBold.ttf',
    ]) {
      final Uint8List bytes = File(fontPath).readAsBytesSync();
      final TtfParser parser = TtfParser(ByteData.sublistView(bytes));
      final Map<int, int> cmap = parser.charToGlyphIndexMap;

      final List<String> missing = <String>[];
      for (final int cp in requiredChars) {
        final int? gid = cmap[cp];
        if (gid == null || gid == 0) {
          missing.add(
            '${String.fromCharCode(cp)} (U+${cp.toRadixString(16).toUpperCase().padLeft(4, '0')})',
          );
        }
      }

      expect(
        missing,
        isEmpty,
        reason:
            '$fontPath is missing ${missing.length} CJK glyph(s): ${missing.join(', ')}',
      );
    }
  });
}
