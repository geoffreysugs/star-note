// Host-side driver for integration_test/p3_screenshots_test.dart: saves P3
// UI audit screenshots to docs/screenshots/p3/.

import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  writeResponseOnFailure: true,
  responseDataCallback: (Map<String, dynamic>? data) async {
    if (data == null) {
      return;
    }
    final Map<String, dynamic> shots =
        (data.remove('screenshots') as Map<String, dynamic>?) ??
        <String, dynamic>{};
    final Directory dir = Directory('docs/screenshots/p3')
      ..createSync(recursive: true);
    for (final MapEntry<String, dynamic> s in shots.entries) {
      final File f = File('${dir.path}/${s.key}.png')
        ..writeAsBytesSync(base64Decode(s.value as String));
      stdout.writeln('screenshot ${f.path}');
    }
  },
);
