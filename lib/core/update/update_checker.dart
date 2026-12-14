import 'dart:async';
import 'dart:convert' show utf8;
import 'dart:io';

import '../geo/place_search.dart' show HttpGet, HttpReply;
import 'app_version.dart';
import 'update_manifest.dart';
import 'update_settings.dart';

/// Outcome of an in-app version check.
enum UpdateCheckStatus {
  /// No check has run yet in this session.
  idle,

  /// No HTTPS release endpoint is configured; startup checks stay silent.
  unconfigured,

  /// Automatic check skipped because the throttle interval has not elapsed.
  throttled,

  /// Installed version is equal to or newer than the published release.
  upToDate,

  /// A newer release is available on the configured HTTPS endpoint.
  updateAvailable,

  /// Network unavailable, timeout, non-200 response, or malformed manifest.
  offlineOrError,
}

/// Immutable result of a single version check.
class UpdateCheckResult {
  const UpdateCheckResult({
    required this.status,
    required this.currentVersion,
    this.latest,
    this.checkedAt,
    this.errorDetail,
  });

  final UpdateCheckStatus status;
  final AppVersion currentVersion;
  final UpdateManifest? latest;
  final DateTime? checkedAt;

  /// Non-sensitive diagnostic reason (e.g. `http_503`, `timeout`, `offline`).
  final String? errorDetail;

  bool get hasUpdate =>
      status == UpdateCheckStatus.updateAvailable && latest != null;
}

/// Checks an HTTPS JSON endpoint for a newer Star Note release.
///
/// Security & reliability guarantees:
/// - Strictly requires `https://` for both the endpoint and any redirects.
/// - Caps response size at [maxResponseBytes] to prevent memory exhaustion.
/// - Never downloads or executes binaries; only parses release metadata and
///   exposes a validated `https://` download link.
/// - Silently skips when unconfigured or throttled, and degrades cleanly when
///   offline.
class UpdateChecker {
  UpdateChecker({
    HttpGet? get,
    DateTime Function()? clock,
    AppVersion? currentVersion,
    this.minAutoCheckInterval = defaultAutoCheckInterval,
    String? userAgent,
  }) : _get = get ?? secureHttpsGet,
       _clock = clock ?? _utcNow,
       currentVersion = currentVersion ?? AppVersion.current,
       userAgent = userAgent ?? defaultUserAgent;

  /// Default minimum interval between automatic startup checks.
  static const Duration defaultAutoCheckInterval = Duration(hours: 24);

  /// Maximum response payload accepted from a version endpoint (256 KiB).
  static const int maxResponseBytes = 256 * 1024;

  /// Maximum HTTPS-to-HTTPS redirects followed per request.
  static const int maxRedirects = 3;

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration requestTimeout = Duration(seconds: 15);

  static String get defaultUserAgent =>
      'StarNote/${AppVersion.current.displayString} (io.starnote)';

  final HttpGet _get;
  final DateTime Function() _clock;
  final AppVersion currentVersion;
  final Duration minAutoCheckInterval;
  final String userAgent;

  Future<UpdateCheckResult>? _inFlight;

  static DateTime _utcNow() => DateTime.now().toUtc();

  /// Runs a version check against [settings.effectiveCheckUri].
  ///
  /// When [manual] is `false` (startup check):
  /// - returns [UpdateCheckStatus.unconfigured] if no URL is configured;
  /// - returns [UpdateCheckStatus.idle] if [UpdateSettings.autoCheckEnabled] is
  ///   `false`;
  /// - returns [UpdateCheckStatus.throttled] (or [UpdateCheckStatus.updateAvailable]
  ///   if a newer [UpdateSettings.cachedLatest] is already known) if
  ///   [minAutoCheckInterval] has not elapsed since [UpdateSettings.lastCheckedAt].
  ///
  /// When [manual] is `true`, bypasses [UpdateSettings.autoCheckEnabled] and
  /// throttling, but still returns [UpdateCheckStatus.unconfigured] if no URL
  /// is set. Never throws network or parse errors.
  Future<UpdateCheckResult> check({
    required UpdateSettings settings,
    bool manual = false,
  }) {
    final Uri? uri = settings.effectiveCheckUri;
    if (uri == null) {
      return Future<UpdateCheckResult>.value(
        UpdateCheckResult(
          status: UpdateCheckStatus.unconfigured,
          currentVersion: currentVersion,
          latest: settings.cachedLatest,
          checkedAt: settings.lastCheckedAt,
        ),
      );
    }

    if (!manual) {
      if (!settings.autoCheckEnabled) {
        return Future<UpdateCheckResult>.value(
          UpdateCheckResult(
            status: UpdateCheckStatus.idle,
            currentVersion: currentVersion,
            latest: settings.cachedLatest,
            checkedAt: settings.lastCheckedAt,
          ),
        );
      }
      final DateTime now = _clock().toUtc();
      final DateTime? last = settings.lastCheckedAt?.toUtc();
      if (last != null) {
        final Duration elapsed = now.difference(last);
        if (!elapsed.isNegative && elapsed < minAutoCheckInterval) {
          final UpdateManifest? cached = settings.cachedLatest;
          if (cached != null && cached.version.isNewerThan(currentVersion)) {
            return Future<UpdateCheckResult>.value(
              UpdateCheckResult(
                status: UpdateCheckStatus.updateAvailable,
                currentVersion: currentVersion,
                latest: cached,
                checkedAt: last,
              ),
            );
          }
          return Future<UpdateCheckResult>.value(
            UpdateCheckResult(
              status: UpdateCheckStatus.throttled,
              currentVersion: currentVersion,
              latest: cached,
              checkedAt: last,
            ),
          );
        }
      }
    }

    final Future<UpdateCheckResult>? existing = _inFlight;
    if (existing != null) {
      return existing;
    }

    final Future<UpdateCheckResult> future = _fetchAndCompare(
      uri,
      previousLatest: settings.cachedLatest,
    );
    _inFlight = future;
    unawaited(
      future.whenComplete(() {
        if (identical(_inFlight, future)) {
          _inFlight = null;
        }
      }),
    );
    return future;
  }

  Future<UpdateCheckResult> _fetchAndCompare(
    Uri uri, {
    UpdateManifest? previousLatest,
  }) async {
    final DateTime checkedAt = _clock().toUtc();
    if (uri.scheme.toLowerCase() != 'https' || uri.host.isEmpty) {
      return UpdateCheckResult(
        status: UpdateCheckStatus.offlineOrError,
        currentVersion: currentVersion,
        latest: previousLatest,
        checkedAt: checkedAt,
        errorDetail: 'insecure_scheme',
      );
    }
    try {
      final HttpReply reply = await _get(uri, <String, String>{
        'User-Agent': userAgent,
        'Accept': 'application/json',
      });
      if (reply.status != HttpStatus.ok) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.offlineOrError,
          currentVersion: currentVersion,
          latest: previousLatest,
          checkedAt: checkedAt,
          errorDetail: 'http_${reply.status}',
        );
      }
      final UpdateManifest manifest = UpdateManifest.parse(reply.body);
      final bool newer = manifest.version.isNewerThan(currentVersion);
      return UpdateCheckResult(
        status: newer
            ? UpdateCheckStatus.updateAvailable
            : UpdateCheckStatus.upToDate,
        currentVersion: currentVersion,
        latest: manifest,
        checkedAt: checkedAt,
      );
    } on TimeoutException {
      return UpdateCheckResult(
        status: UpdateCheckStatus.offlineOrError,
        currentVersion: currentVersion,
        latest: previousLatest,
        checkedAt: checkedAt,
        errorDetail: 'timeout',
      );
    } on SocketException {
      return UpdateCheckResult(
        status: UpdateCheckStatus.offlineOrError,
        currentVersion: currentVersion,
        latest: previousLatest,
        checkedAt: checkedAt,
        errorDetail: 'offline',
      );
    } on TlsException {
      return UpdateCheckResult(
        status: UpdateCheckStatus.offlineOrError,
        currentVersion: currentVersion,
        latest: previousLatest,
        checkedAt: checkedAt,
        errorDetail: 'tls_error',
      );
    } on HttpException {
      return UpdateCheckResult(
        status: UpdateCheckStatus.offlineOrError,
        currentVersion: currentVersion,
        latest: previousLatest,
        checkedAt: checkedAt,
        errorDetail: 'http_error',
      );
    } on FormatException {
      return UpdateCheckResult(
        status: UpdateCheckStatus.offlineOrError,
        currentVersion: currentVersion,
        latest: previousLatest,
        checkedAt: checkedAt,
        errorDetail: 'invalid_manifest',
      );
    } on Object {
      return UpdateCheckResult(
        status: UpdateCheckStatus.offlineOrError,
        currentVersion: currentVersion,
        latest: previousLatest,
        checkedAt: checkedAt,
        errorDetail: 'unexpected',
      );
    }
  }

  /// Resolves and validates the next HTTPS redirect target.
  ///
  /// Throws [HttpException] when [location] is missing/blank, [hop] has
  /// reached [maxRedirects], or the resolved URI is not an `https://` URL
  /// with a non-empty host and no embedded credentials.
  static Uri nextRedirectTarget(Uri current, String? location, int hop) {
    final String? trimmed = location?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      throw const HttpException('Redirect without Location header');
    }
    if (hop >= maxRedirects) {
      throw const HttpException('Too many redirects');
    }
    final Uri next;
    try {
      next = current.resolve(trimmed);
    } on FormatException {
      throw const HttpException('Malformed redirect Location header');
    }
    if (next.scheme.toLowerCase() != 'https' ||
        next.host.isEmpty ||
        next.userInfo.isNotEmpty) {
      throw const HttpException('Non-HTTPS redirect target rejected');
    }
    return next;
  }

  /// Reads all bytes from [body], throwing [FormatException] if the total
  /// exceeds [limit] bytes.
  static Future<List<int>> readCapped(
    Stream<List<int>> body, {
    int limit = maxResponseBytes,
  }) async {
    final List<int> bytes = <int>[];
    await for (final List<int> chunk in body) {
      if (bytes.length + chunk.length > limit) {
        throw const FormatException('Update response exceeds size limit');
      }
      bytes.addAll(chunk);
    }
    return bytes;
  }

  /// Safe HTTPS-only GET implementation using `dart:io`'s [HttpClient].
  ///
  /// Enforces HTTPS on the initial URL and every redirect target, applies
  /// strict timeouts, and caps the response body at [maxResponseBytes].
  static Future<HttpReply> secureHttpsGet(
    Uri uri,
    Map<String, String> headers,
  ) async {
    if (uri.scheme.toLowerCase() != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw const HttpException('Non-HTTPS update URL rejected');
    }
    final HttpClient client = HttpClient()..connectionTimeout = connectTimeout;
    try {
      Uri current = uri;
      for (int hop = 0; hop <= maxRedirects; hop++) {
        final HttpClientRequest request = await client
            .getUrl(current)
            .timeout(requestTimeout);
        request.followRedirects = false;
        headers.forEach(request.headers.set);

        final HttpClientResponse response = await request.close().timeout(
          requestTimeout,
        );

        if (_isRedirect(response.statusCode)) {
          final String? location = response.headers.value(
            HttpHeaders.locationHeader,
          );
          await response.drain<void>().timeout(requestTimeout);
          current = nextRedirectTarget(current, location, hop);
          continue;
        }

        final List<int> bytes = await readCapped(
          response.timeout(requestTimeout),
        );
        final String body = utf8.decode(bytes);
        return (status: response.statusCode, body: body);
      }
      throw const HttpException('Too many redirects');
    } finally {
      client.close(force: true);
    }
  }

  static bool _isRedirect(int statusCode) =>
      statusCode == HttpStatus.movedPermanently ||
      statusCode == HttpStatus.found ||
      statusCode == HttpStatus.seeOther ||
      statusCode == HttpStatus.temporaryRedirect ||
      statusCode == HttpStatus.permanentRedirect;
}
