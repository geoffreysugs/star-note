// Host-side driver for integration_test/device_test.dart: saves the
// screenshots and the device report that the test sends back.

import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  writeResponseOnFailure: true,
  responseDataCallback: (Map<String, dynamic>? data) async {
    if (data == null) {
      return;
    }
    final String platform = data['platform'] as String;
    final Map<String, dynamic> shots =
        (data.remove('screenshots') as Map<String, dynamic>?) ??
        <String, dynamic>{};
    final Directory dir = Directory('docs/screenshots/p0')
      ..createSync(recursive: true);
    for (final MapEntry<String, dynamic> s in shots.entries) {
      final File f = File('${dir.path}/$platform-${s.key}.png')
        ..writeAsBytesSync(base64Decode(s.value as String));
      stdout.writeln('screenshot ${f.path}');
    }
    final File out = File('build/device_report_$platform.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(const JsonEncoder.withIndent('  ').convert(data));
    stdout.writeln('report ${out.path}');
    stdout.writeln(out.readAsStringSync());
  },
);
