import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/place_search.dart' show HttpReply;
import 'package:star_note/core/update/app_version.dart';
import 'package:star_note/core/update/external_link.dart';
import 'package:star_note/core/update/update_checker.dart';
import 'package:star_note/core/update/update_manifest.dart';
import 'package:star_note/core/update/update_settings.dart';

void main() {
  group('UpdateChecker', () {
    const String endpoint = 'https://starnote.example/latest.json';

    test('silently returns unconfigured when no URL is set', () async {
      int calls = 0;
      final UpdateChecker checker = UpdateChecker(
        get: (Uri uri, Map<String, String> headers) async {
          calls++;
          return (status: 200, body: '{}');
        },
        currentVersion: AppVersion.parse('1.0.0+1'),
      );

      final UpdateCheckResult res = await checker.check(
        settings: const UpdateSettings(),
      );
      expect(res.status, UpdateCheckStatus.unconfigured);
      expect(calls, 0);
    });

    test(
      'respects autoCheckEnabled=false on automatic check, allows manual',
      () async {
        int calls = 0;
        final UpdateChecker checker = UpdateChecker(
          get: (Uri uri, Map<String, String> headers) async {
            calls++;
            return (
              status: 200,
              body: jsonEncode(<String, Object>{
                'version': '1.0.0',
                'downloadUrl': 'https://starnote.example/v1.0.0',
              }),
            );
          },
          currentVersion: AppVersion.parse('1.0.0+1'),
        );

        const UpdateSettings settings = UpdateSettings(
          checkUrl: endpoint,
          autoCheckEnabled: false,
        );

        final UpdateCheckResult autoRes = await checker.check(
          settings: settings,
        );
        expect(autoRes.status, UpdateCheckStatus.idle);
        expect(calls, 0);

        final UpdateCheckResult manualRes = await checker.check(
          settings: settings,
          manual: true,
        );
        expect(manualRes.status, UpdateCheckStatus.upToDate);
        expect(calls, 1);
      },
    );

    test(
      'throttles automatic checks within interval and bypasses on manual',
      () async {
        DateTime now = DateTime.utc(2026, 12, 14, 12);
        int calls = 0;
        final UpdateChecker checker = UpdateChecker(
          get: (Uri uri, Map<String, String> headers) async {
            calls++;
            return (
              status: 200,
              body: jsonEncode(<String, Object>{
                'version': '1.1.0',
                'downloadUrl': 'https://starnote.example/v1.1.0',
                'notes': <String, String>{'en': 'New features'},
              }),
            );
          },
          clock: () => now,
          currentVersion: AppVersion.parse('1.0.0+1'),
        );

        final UpdateSettings recentlyChecked = UpdateSettings(
          checkUrl: endpoint,
          lastCheckedAt: now.subtract(const Duration(hours: 6)),
        );

        final UpdateCheckResult throttled = await checker.check(
          settings: recentlyChecked,
        );
        expect(throttled.status, UpdateCheckStatus.throttled);
        expect(calls, 0);

        // Manual check bypasses throttle.
        final UpdateCheckResult manual = await checker.check(
          settings: recentlyChecked,
          manual: true,
        );
        expect(manual.status, UpdateCheckStatus.updateAvailable);
        expect(manual.latest?.version.displayString, '1.1.0');
        expect(calls, 1);

        // After 25 hours, automatic check runs again.
        now = now.add(const Duration(hours: 25));
        final UpdateCheckResult afterInterval = await checker.check(
          settings: recentlyChecked,
        );
        expect(afterInterval.status, UpdateCheckStatus.updateAvailable);
        expect(calls, 2);
      },
    );

    test(
      'throttled check still surfaces cached newer version without network',
      () async {
        final DateTime now = DateTime.utc(2026, 12, 14, 12);
        int calls = 0;
        final UpdateChecker checker = UpdateChecker(
          get: (Uri uri, Map<String, String> headers) async {
            calls++;
            return (status: 200, body: '{}');
          },
          clock: () => now,
          currentVersion: AppVersion.parse('1.0.0+1'),
        );

        final UpdateSettings settings = UpdateSettings(
          checkUrl: endpoint,
          lastCheckedAt: now.subtract(const Duration(hours: 1)),
          cachedLatest: UpdateManifest(
            version: AppVersion.parse('1.2.0'),
            downloadUrl: Uri.parse('https://starnote.example/v1.2.0'),
          ),
        );

        final UpdateCheckResult res = await checker.check(settings: settings);
        expect(res.status, UpdateCheckStatus.updateAvailable);
        expect(res.latest?.version.displayString, '1.2.0');
        expect(calls, 0);
      },
    );

    test(
      'degrades cleanly on offline, timeout, HTTP error, and bad JSON',
      () async {
        Future<UpdateCheckResult> runWith(
          Future<HttpReply> Function(Uri, Map<String, String>) handler,
        ) {
          final UpdateChecker checker = UpdateChecker(
            get: handler,
            currentVersion: AppVersion.parse('1.0.0+1'),
          );
          return checker.check(
            settings: const UpdateSettings(checkUrl: endpoint),
            manual: true,
          );
        }

        final UpdateCheckResult offline = await runWith(
          (Uri _, Map<String, String> _) => Future<HttpReply>.error(
            const SocketException('No route to host'),
          ),
        );
        expect(offline.status, UpdateCheckStatus.offlineOrError);
        expect(offline.errorDetail, 'offline');

        final UpdateCheckResult timeout = await runWith(
          (Uri _, Map<String, String> _) =>
              Future<HttpReply>.error(TimeoutException('Timed out')),
        );
        expect(timeout.status, UpdateCheckStatus.offlineOrError);
        expect(timeout.errorDetail, 'timeout');

        final UpdateCheckResult http503 = await runWith(
          (Uri _, Map<String, String> _) async =>
              (status: 503, body: 'Service Unavailable'),
        );
        expect(http503.status, UpdateCheckStatus.offlineOrError);
        expect(http503.errorDetail, 'http_503');

        final UpdateCheckResult badJson = await runWith(
          (Uri _, Map<String, String> _) async =>
              (status: 200, body: 'not-json'),
        );
        expect(badJson.status, UpdateCheckStatus.offlineOrError);
        expect(badJson.errorDetail, 'invalid_manifest');
      },
    );

    test('deduplicates concurrent in-flight checks', () async {
      int calls = 0;
      final Completer<HttpReply> completer = Completer<HttpReply>();
      final UpdateChecker checker = UpdateChecker(
        get: (Uri uri, Map<String, String> headers) {
          calls++;
          expect(headers['Accept'], 'application/json');
          expect(headers['User-Agent'], contains('StarNote/'));
          return completer.future;
        },
        currentVersion: AppVersion.parse('1.0.0+1'),
      );

      const UpdateSettings settings = UpdateSettings(checkUrl: endpoint);
      final Future<UpdateCheckResult> f1 = checker.check(
        settings: settings,
        manual: true,
      );
      final Future<UpdateCheckResult> f2 = checker.check(
        settings: settings,
        manual: true,
      );

      completer.complete((
        status: 200,
        body: jsonEncode(<String, Object>{
          'version': '1.0.1',
          'downloadUrl': 'https://starnote.example/v1.0.1',
        }),
      ));

      final List<UpdateCheckResult> results = await Future.wait(
        <Future<UpdateCheckResult>>[f1, f2],
      );
      expect(calls, 1);
      expect(results[0].status, UpdateCheckStatus.updateAvailable);
      expect(results[1].status, UpdateCheckStatus.updateAvailable);
    });
  });

  group('ExternalLinkOpener', () {
    test('only invokes launcher for validated HTTPS URLs', () async {
      final List<Uri> launched = <Uri>[];
      final ExternalLinkOpener opener = ExternalLinkOpener(
        customLauncher: (Uri uri) async {
          launched.add(uri);
          return true;
        },
      );

      expect(
        await opener.openHttpsUrl(Uri.parse('https://starnote.example/v1.1.0')),
        isTrue,
      );
      expect(launched.length, 1);

      expect(
        await opener.openHttpsUrl(Uri.parse('http://starnote.example/v1.1.0')),
        isFalse,
      );
      expect(
        await opener.openHttpsUrl(Uri.parse('file:///C:/evil.exe')),
        isFalse,
      );
      expect(launched.length, 1);
    });
  });
}
