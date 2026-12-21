import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../account/account_models.dart';
import '../account/account_service.dart';
import '../store/user_database.dart';
import 'sync_conflict.dart';
import 'sync_models.dart';
import 'sync_remote.dart';

/// Authenticated user ID and Firebase ID token supplied to
/// [FirestoreSyncRemote].
///
/// Security invariant: [toString] never prints [idToken].
class SyncAuthCredentials {
  const SyncAuthCredentials({required this.uid, required this.idToken});

  final String uid;
  final String idToken;

  @override
  String toString() => 'SyncAuthCredentials(uid=$uid, idToken=[redacted])';
}

/// Supplies valid Firebase ID tokens for [FirestoreSyncRemote] requests.
abstract interface class SyncAuthTokenProvider {
  /// Returns the signed-in user's UID and a fresh ID token, or `null` if no
  /// user is currently signed in.
  ///
  /// When [forceRefresh] is `true` (for example after an HTTP 401 from
  /// Firestore), implementations should refresh the token even if it has not
  /// yet reached its local expiry timestamp.
  Future<SyncAuthCredentials?> getCredentials({bool forceRefresh = false});
}

/// Default [SyncAuthTokenProvider] bridging [AccountService] with
/// [FirestoreSyncRemote].
///
/// Automatically refreshes expired tokens (with a configurable clock skew) and
/// notifies [onSessionUpdated] whenever a refreshed [AuthSession] is obtained.
class AccountServiceTokenProvider implements SyncAuthTokenProvider {
  AccountServiceTokenProvider({
    required this.accountService,
    required this.readSession,
    this.onSessionUpdated,
    DateTime Function()? nowUtc,
    this.expirySkew = const Duration(minutes: 2),
  }) : _nowUtc = nowUtc ?? _defaultNowUtc;

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  final AccountService accountService;
  final AuthSession? Function() readSession;
  final void Function(AuthSession session)? onSessionUpdated;
  final DateTime Function() _nowUtc;
  final Duration expirySkew;

  @override
  Future<SyncAuthCredentials?> getCredentials({
    bool forceRefresh = false,
  }) async {
    final AuthSession? current = readSession();
    if (current == null) {
      return null;
    }

    if (!forceRefresh && !current.isExpiredAt(_nowUtc(), skew: expirySkew)) {
      return SyncAuthCredentials(
        uid: current.user.uid,
        idToken: current.idToken,
      );
    }

    final AccountResult<AuthSession> refreshed = await accountService
        .refreshSession(current);
    switch (refreshed) {
      case AccountSuccess<AuthSession>(:final AuthSession value):
        onSessionUpdated?.call(value);
        return SyncAuthCredentials(uid: value.user.uid, idToken: value.idToken);
      case AccountFailure<AuthSession>(:final AccountError error):
        throw SyncRemoteException(
          _mapAccountErrorToSyncError(error.code),
          'token refresh failed (${error.code.name})',
        );
    }
  }

  static SyncErrorKind _mapAccountErrorToSyncError(AccountErrorCode code) {
    return switch (code) {
      AccountErrorCode.networkError => SyncErrorKind.offline,
      AccountErrorCode.tooManyRequests => SyncErrorKind.rateLimited,
      AccountErrorCode.serviceError => SyncErrorKind.serverError,
      AccountErrorCode.sessionExpired ||
      AccountErrorCode.userDisabled ||
      AccountErrorCode.notConfigured ||
      AccountErrorCode.invalidCredentials => SyncErrorKind.unauthorized,
      _ => SyncErrorKind.unauthorized,
    };
  }
}

/// Low-level HTTP response returned by [FirestoreHttpTransport].
class FirestoreHttpResponse {
  const FirestoreHttpResponse({
    required this.statusCode,
    required this.headers,
    required this.body,
  });

  final int statusCode;

  /// Lowercased HTTP header names mapped to their joined value.
  final Map<String, String> headers;
  final String body;
}

/// Injectable HTTP transport for Firestore REST API v1 requests.
///
/// Tests inject a fake implementation so unit tests never touch the network.
abstract interface class FirestoreHttpTransport {
  Future<FirestoreHttpResponse> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
    String? body,
  });
}

/// Production `dart:io` [HttpClient] transport for Firestore REST API v1.
///
/// Security guarantees:
/// - Strictly requires `https://` with a non-empty host and no embedded
///   userInfo.
/// - Disables HTTP redirects (`followRedirects = false`) so Bearer ID tokens
///   can never be forwarded to a third-party host.
/// - Enforces explicit connect timeout, request timeout, and response byte cap.
class DartIoFirestoreTransport implements FirestoreHttpTransport {
  const DartIoFirestoreTransport({this.userAgent = defaultUserAgent});

  static const String defaultUserAgent = 'StarNote/1.0 (FirestoreSync)';

  final String userAgent;

  /// Validates that [uri] is a clean `https://` URL with no embedded userInfo.
  static void assertSecureHttpsUri(Uri uri) {
    if (uri.scheme.toLowerCase() != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw const HttpException('Firestore endpoint must be a clean https URL');
    }
  }

  @override
  Future<FirestoreHttpResponse> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
    String? body,
  }) async {
    assertSecureHttpsUri(uri);
    final HttpClient client = HttpClient()..connectionTimeout = connectTimeout;
    try {
      final HttpClientRequest request = await client
          .openUrl(method, uri)
          .timeout(requestTimeout);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.userAgentHeader, userAgent);
      headers.forEach(request.headers.set);
      if (body != null) {
        final List<int> bodyBytes = utf8.encode(body);
        request.headers.contentLength = bodyBytes.length;
        request.add(bodyBytes);
      }

      final HttpClientResponse response = await request.close().timeout(
        requestTimeout,
      );
      final Map<String, String> responseHeaders = _flattenHeaders(
        response.headers,
      );
      final List<int> bytes = await _readCapped(
        response.timeout(requestTimeout),
        maxResponseBytes,
      );
      return FirestoreHttpResponse(
        statusCode: response.statusCode,
        headers: responseHeaders,
        body: utf8.decode(bytes, allowMalformed: true),
      );
    } finally {
      client.close(force: true);
    }
  }

  static Map<String, String> _flattenHeaders(HttpHeaders headers) {
    final Map<String, String> out = <String, String>{};
    headers.forEach((String name, List<String> values) {
      out[name.toLowerCase()] = values.join(', ');
    });
    return out;
  }

  static Future<List<int>> _readCapped(
    Stream<List<int>> stream,
    int maxBytes,
  ) async {
    final List<int> out = <int>[];
    await for (final List<int> chunk in stream) {
      if (out.length + chunk.length > maxBytes) {
        throw const FormatException(
          'Firestore API response exceeds size limit',
        );
      }
      out.addAll(chunk);
    }
    return out;
  }
}

/// Production [SyncRemote] backed by Cloud Firestore REST API v1 over
/// `dart:io` [HttpClient].
///
/// Data layout under `projects/{projectId}/databases/(default)/documents`:
/// - `users/{uid}/sync_records/{recordDocId}`: versioned [SyncRecord]s ordered
///   by server-assigned `serverTime` (`REQUEST_TIME` transform).
/// - `users/{uid}/sync_thumbnails/{thumbDocId}`: optional journal photo
///   thumbnails strictly capped at [maxThumbnailBytes] (default 64 KiB).
///
/// Concurrency & LWW:
/// - [push] reads existing remote documents via `documents:batchGet`, applies
///   deterministic [compareLwwPreference], skips no-op writes, returns remote
///   winners in [SyncPushOutcome.rejectedWithRemote], and writes local winners
///   atomically via `documents:commit` with `currentDocument` preconditions.
/// - On `FAILED_PRECONDITION`/`ALREADY_EXISTS`/`ABORTED` contention, the chunk
///   is re-read and re-evaluated up to [maxConflictRetries] times.
/// - On HTTP 401, forces a single token refresh via [authProvider] and retries.
class FirestoreSyncRemote implements SyncRemote {
  FirestoreSyncRemote({
    required this.projectId,
    required this.authProvider,
    this.databaseId = defaultDatabaseId,
    FirestoreHttpTransport? transport,
    this.connectTimeout = const Duration(seconds: 15),
    this.requestTimeout = const Duration(seconds: 25),
    this.maxResponseBytes = 4 * 1024 * 1024,
    this.maxThumbnailBytes = SyncOptions.defaultMaxThumbnailBytes,
    this.maxPushChunkSize = 100,
    this.maxConflictRetries = 2,
    Uri? firestoreBaseUri,
  }) : _transport = transport ?? const DartIoFirestoreTransport(),
       firestoreBaseUri = firestoreBaseUri ?? defaultFirestoreBaseUri {
    if (projectId.trim().isEmpty) {
      throw ArgumentError('projectId must not be empty');
    }
    if (databaseId.trim().isEmpty) {
      throw ArgumentError('databaseId must not be empty');
    }
    if (maxThumbnailBytes <= 0) {
      throw ArgumentError('maxThumbnailBytes must be > 0');
    }
    if (maxPushChunkSize <= 0 || maxPushChunkSize > 100) {
      throw ArgumentError('maxPushChunkSize must be in 1..100');
    }
    if (maxConflictRetries < 0) {
      throw ArgumentError('maxConflictRetries must be >= 0');
    }
  }

  static const String defaultDatabaseId = '(default)';
  static const String syncRecordsCollection = 'sync_records';
  static const String syncThumbnailsCollection = 'sync_thumbnails';
  static const int recordSchemaVersion = 1;

  // Client-side mirrors of firebase/firestore.rules isValidSyncRecord() limits.
  // Keep in sync with firebase/firestore.rules.
  static const int maxRecordIdLength = 256;
  static const int maxSourceDeviceIdLength = 128;
  static const int maxPayloadJsonLength = 262144;

  static final Uri defaultFirestoreBaseUri = Uri.parse(
    'https://firestore.googleapis.com/v1',
  );

  final String projectId;
  final String databaseId;
  final SyncAuthTokenProvider authProvider;
  final FirestoreHttpTransport _transport;
  final Duration connectTimeout;
  final Duration requestTimeout;
  final int maxResponseBytes;
  final int maxThumbnailBytes;
  final int maxPushChunkSize;
  final int maxConflictRetries;
  final Uri firestoreBaseUri;

  /// Deterministic, URL-safe, Firestore-safe document ID for a [SyncRecordKey].
  static String recordDocumentId(SyncRecordKey key) {
    final String encodedId = base64UrlEncode(utf8.encode(key.id))
        .replaceAll('=', '');
    return '${key.collection.name}_$encodedId';
  }

  /// Deterministic, URL-safe, Firestore-safe document ID for a thumbnail.
  static String thumbnailDocumentId({
    required String entryId,
    required String attachmentId,
  }) {
    final String encoded = base64UrlEncode(
      utf8.encode('$entryId\u0000$attachmentId'),
    ).replaceAll('=', '');
    return 't_$encoded';
  }

  String get _databaseRoot => 'projects/$projectId/databases/$databaseId';
  String get _documentsRoot => '$_databaseRoot/documents';

  String _userRoot(String uid) => '$_documentsRoot/users/$uid';

  String _recordDocumentName(String uid, SyncRecordKey key) =>
      '${_userRoot(uid)}/$syncRecordsCollection/${recordDocumentId(key)}';

  String _thumbnailDocumentName(
    String uid, {
    required String entryId,
    required String attachmentId,
  }) =>
      '${_userRoot(uid)}/$syncThumbnailsCollection/'
      '${thumbnailDocumentId(entryId: entryId, attachmentId: attachmentId)}';

  Uri _endpointUri(String suffix) {
    final String basePath = firestoreBaseUri.path.endsWith('/')
        ? firestoreBaseUri.path.substring(0, firestoreBaseUri.path.length - 1)
        : firestoreBaseUri.path;
    return firestoreBaseUri.replace(path: '$basePath/$suffix');
  }

  @override
  Future<SyncPullPage> pull({required int limit, String? cursor}) async {
    if (limit <= 0) {
      throw const SyncRemoteException(
        SyncErrorKind.invalidData,
        'pull limit must be > 0',
      );
    }

    final _ParsedCursor parsedCursor = _parseCursor(cursor);

    final Map<String, Object?> structuredQuery = <String, Object?>{
      'from': <Map<String, Object?>>[
        <String, Object?>{'collectionId': syncRecordsCollection},
      ],
      'orderBy': <Map<String, Object?>>[
        <String, Object?>{
          'field': <String, Object?>{'fieldPath': 'serverTime'},
          'direction': 'ASCENDING',
        },
        <String, Object?>{
          'field': <String, Object?>{'fieldPath': '__name__'},
          'direction': 'ASCENDING',
        },
      ],
      'limit': limit + 1,
    };

    if (parsedCursor.documentName != null) {
      structuredQuery['startAt'] = <String, Object?>{
        'values': <Map<String, Object?>>[
          <String, Object?>{
            'timestampValue': _microsToRfc3339(parsedCursor.revisionMicros),
          },
          <String, Object?>{'referenceValue': parsedCursor.documentName},
        ],
        'before': false,
      };
    } else if (parsedCursor.revisionMicros > 0) {
      structuredQuery['where'] = <String, Object?>{
        'fieldFilter': <String, Object?>{
          'field': <String, Object?>{'fieldPath': 'serverTime'},
          'op': 'GREATER_THAN',
          'value': <String, Object?>{
            'timestampValue': _microsToRfc3339(parsedCursor.revisionMicros),
          },
        },
      };
    }

    final _AuthorizedResponse authResp = await _sendAuthorized(
      method: 'POST',
      buildUri: (String uid) => _endpointUri('${_userRoot(uid)}:runQuery'),
      body: jsonEncode(<String, Object?>{'structuredQuery': structuredQuery}),
    );

    final Object? decoded = _decodeJson(authResp.response.body);
    if (decoded is! List<Object?>) {
      throw const SyncRemoteException(
        SyncErrorKind.invalidData,
        'Firestore runQuery response is not a JSON array',
      );
    }

    final List<_RemoteDocEntry> entries = <_RemoteDocEntry>[];
    for (final Object? item in decoded) {
      if (item is! Map<String, Object?>) {
        continue;
      }
      final Object? docObj = item['document'];
      if (docObj == null) {
        continue;
      }
      if (docObj is! Map<String, Object?>) {
        throw const SyncRemoteException(
          SyncErrorKind.invalidData,
          'Firestore runQuery entry contains malformed document',
        );
      }
      entries.add(_parseSyncDocument(docObj));
    }

    final bool hasMore = entries.length > limit;
    final List<_RemoteDocEntry> pageEntries = hasMore
        ? entries.sublist(0, limit)
        : entries;

    final int latestRevision = pageEntries.isEmpty
        ? parsedCursor.revisionMicros
        : pageEntries.last.revisionMicros;

    final String? nextCursor = hasMore
        ? '${pageEntries.last.revisionMicros}|${pageEntries.last.documentName}'
        : null;

    return SyncPullPage(
      records: <SyncRecord>[
        for (final _RemoteDocEntry e in pageEntries) e.record,
      ],
      latestRevision: latestRevision,
      nextCursor: nextCursor,
    );
  }

  @override
  Future<SyncPushOutcome> push(List<SyncRecord> records) async {
    if (records.isEmpty) {
      return SyncPushOutcome();
    }

    // Filter out any local-only preferences defensively.
    final List<SyncRecord> filtered = <SyncRecord>[
      for (final SyncRecord r in records)
        if (!(r.collection == SyncCollection.preferences &&
            PreferenceKeys.isLocalOnly(r.id)))
          r,
    ];
    if (filtered.isEmpty) {
      return SyncPushOutcome();
    }

    // Fail fast before any network call if a record violates Firestore rule
    // size limits; otherwise Firestore returns HTTP 403 PERMISSION_DENIED,
    // which would be misclassified as unauthorized and stall the whole chunk.
    for (final SyncRecord record in filtered) {
      _validateRecordLimits(record);
    }

    final List<SyncRecord> accepted = <SyncRecord>[];
    final List<SyncRecord> rejectedWithRemote = <SyncRecord>[];

    for (int offset = 0; offset < filtered.length; offset += maxPushChunkSize) {
      final int end = (offset + maxPushChunkSize).clamp(0, filtered.length);
      final List<SyncRecord> chunk = filtered.sublist(offset, end);
      final SyncPushOutcome chunkOutcome = await _pushChunk(chunk);
      accepted.addAll(chunkOutcome.accepted);
      rejectedWithRemote.addAll(chunkOutcome.rejectedWithRemote);
    }

    return SyncPushOutcome(
      accepted: accepted,
      rejectedWithRemote: rejectedWithRemote,
    );
  }

  Future<SyncPushOutcome> _pushChunk(List<SyncRecord> chunk) async {
    // Deduplicate any repeated keys within the chunk using LWW preference so
    // Firestore batchGet/commit never receives duplicate document paths.
    final Map<SyncRecordKey, SyncRecord> deduped =
        <SyncRecordKey, SyncRecord>{};
    for (final SyncRecord record in chunk) {
      final SyncRecord? prev = deduped[record.key];
      if (prev == null || compareLwwPreference(record, prev) > 0) {
        deduped[record.key] = record;
      }
    }
    final List<SyncRecord> uniqueChunk = deduped.values.toList();

    int attempt = 0;
    while (true) {
      // Step 1: batchGet existing remote versions for LWW comparison.
      final Map<SyncRecordKey, _RemoteDocEntry> existingByKey =
          await _batchGetRecords(uniqueChunk);

      final List<SyncRecord> accepted = <SyncRecord>[];
      final List<SyncRecord> rejectedWithRemote = <SyncRecord>[];
      final List<SyncRecord> toWrite = <SyncRecord>[];
      final List<String?> existingUpdateTimes = <String?>[];

      for (final SyncRecord incoming in uniqueChunk) {
        final _RemoteDocEntry? existing = existingByKey[incoming.key];
        if (existing != null) {
          final int cmp = compareLwwPreference(incoming, existing.record);
          if (cmp < 0) {
            rejectedWithRemote.add(existing.record);
            continue;
          }
          if (cmp == 0) {
            accepted.add(existing.record);
            continue;
          }
        }
        toWrite.add(incoming);
        existingUpdateTimes.add(existing?.updateTime);
      }

      if (toWrite.isEmpty) {
        return SyncPushOutcome(
          accepted: accepted,
          rejectedWithRemote: rejectedWithRemote,
        );
      }

      // Step 2: Atomic commit with currentDocument preconditions.
      try {
        final List<SyncRecord> committed = await _commitRecords(
          toWrite,
          existingUpdateTimes,
        );
        accepted.addAll(committed);
        return SyncPushOutcome(
          accepted: accepted,
          rejectedWithRemote: rejectedWithRemote,
        );
      } on _PreconditionConflictException {
        if (attempt >= maxConflictRetries) {
          throw const SyncRemoteException(
            SyncErrorKind.serverError,
            'Firestore commit conflict after retries',
          );
        }
        attempt++;
      }
    }
  }

  Future<Map<SyncRecordKey, _RemoteDocEntry>> _batchGetRecords(
    List<SyncRecord> records,
  ) async {
    final _AuthorizedResponse authResp = await _sendAuthorized(
      method: 'POST',
      buildUri: (_) => _endpointUri('$_documentsRoot:batchGet'),
      buildBody: (String uid) => jsonEncode(<String, Object?>{
        'documents': <String>[
          for (final SyncRecord r in records) _recordDocumentName(uid, r.key),
        ],
      }),
    );

    final Object? decoded = _decodeJson(authResp.response.body);
    if (decoded is! List<Object?>) {
      throw const SyncRemoteException(
        SyncErrorKind.invalidData,
        'Firestore batchGet response is not a JSON array',
      );
    }

    final Map<SyncRecordKey, _RemoteDocEntry> out =
        <SyncRecordKey, _RemoteDocEntry>{};
    for (final Object? item in decoded) {
      if (item is! Map<String, Object?>) {
        continue;
      }
      final Object? found = item['found'];
      if (found == null) {
        continue;
      }
      if (found is! Map<String, Object?>) {
        throw const SyncRemoteException(
          SyncErrorKind.invalidData,
          'Firestore batchGet found entry is malformed',
        );
      }
      final _RemoteDocEntry entry = _parseSyncDocument(found);
      out[entry.record.key] = entry;
    }
    return out;
  }

  Future<List<SyncRecord>> _commitRecords(
    List<SyncRecord> records,
    List<String?> existingUpdateTimes,
  ) async {
    final _AuthorizedResponse authResp = await _sendAuthorized(
      method: 'POST',
      buildUri: (_) => _endpointUri('$_documentsRoot:commit'),
      buildBody: (String uid) {
        final List<Map<String, Object?>> writes = <Map<String, Object?>>[];
        for (int i = 0; i < records.length; i++) {
          final SyncRecord record = records[i];
          final String? prevUpdateTime = existingUpdateTimes[i];
          final String docName = _recordDocumentName(uid, record.key);
          writes.add(<String, Object?>{
            'update': <String, Object?>{
              'name': docName,
              'fields': _encodeSyncRecordFields(record),
            },
            'updateTransforms': <Map<String, Object?>>[
              <String, Object?>{
                'fieldPath': 'serverTime',
                'setToServerValue': 'REQUEST_TIME',
              },
            ],
            'currentDocument': prevUpdateTime != null
                ? <String, Object?>{'updateTime': prevUpdateTime}
                : <String, Object?>{'exists': false},
          });
        }
        return jsonEncode(<String, Object?>{'writes': writes});
      },
      treatPreconditionAsConflict: true,
    );

    final Object? decoded = _decodeJson(authResp.response.body);
    if (decoded is! Map<String, Object?>) {
      throw const SyncRemoteException(
        SyncErrorKind.invalidData,
        'Firestore commit response is not a JSON object',
      );
    }

    final int? commitMicros = _parseOptionalRfc3339Micros(
      decoded['commitTime'],
    );
    final Object? writeResultsRaw = decoded['writeResults'];
    final List<Object?> writeResults = writeResultsRaw is List<Object?>
        ? writeResultsRaw
        : const <Object?>[];

    final List<SyncRecord> committed = <SyncRecord>[];
    for (int i = 0; i < records.length; i++) {
      int? revMicros = commitMicros;
      if (i < writeResults.length && writeResults[i] is Map<String, Object?>) {
        final Map<String, Object?> wr =
            writeResults[i]! as Map<String, Object?>;
        revMicros =
            _parseOptionalRfc3339Micros(wr['updateTime']) ?? commitMicros;
      }
      committed.add(records[i].copyWith(remoteRevision: revMicros));
    }
    return committed;
  }

  @override
  Future<void> uploadThumbnail(SyncThumbnail thumbnail) async {
    if (thumbnail.byteLength > maxThumbnailBytes) {
      throw SyncRemoteException(
        SyncErrorKind.invalidData,
        'thumbnail size ${thumbnail.byteLength} exceeds cap $maxThumbnailBytes',
      );
    }
    if (!_allowedThumbnailMimeTypes.contains(thumbnail.mimeType)) {
      throw SyncRemoteException(
        SyncErrorKind.invalidData,
        'unsupported thumbnail mimeType: ${thumbnail.mimeType}',
      );
    }

    await _sendAuthorized(
      method: 'PATCH',
      buildUri: (String uid) => _endpointUri(
        _thumbnailDocumentName(
          uid,
          entryId: thumbnail.entryId,
          attachmentId: thumbnail.attachmentId,
        ),
      ),
      body: jsonEncode(<String, Object?>{
        'fields': <String, Object?>{
          'entryId': <String, Object?>{'stringValue': thumbnail.entryId},
          'attachmentId': <String, Object?>{
            'stringValue': thumbnail.attachmentId,
          },
          'mimeType': <String, Object?>{'stringValue': thumbnail.mimeType},
          'updatedAtMs': <String, Object?>{
            'integerValue': thumbnail.updatedAtMs.toString(),
          },
          'byteLength': <String, Object?>{
            'integerValue': thumbnail.byteLength.toString(),
          },
          'data': <String, Object?>{
            'bytesValue': base64Encode(thumbnail.bytes),
          },
        },
      }),
    );
  }

  @override
  Future<SyncThumbnail?> downloadThumbnail({
    required String entryId,
    required String attachmentId,
  }) async {
    if (entryId.isEmpty || attachmentId.isEmpty) {
      throw const SyncRemoteException(
        SyncErrorKind.invalidData,
        'thumbnail entryId and attachmentId must not be empty',
      );
    }

    final _AuthorizedResponse authResp = await _sendAuthorized(
      method: 'GET',
      buildUri: (String uid) => _endpointUri(
        _thumbnailDocumentName(
          uid,
          entryId: entryId,
          attachmentId: attachmentId,
        ),
      ),
      allowNotFound: true,
    );

    if (authResp.response.statusCode == 404) {
      return null;
    }

    final Object? decoded = _decodeJson(authResp.response.body);
    if (decoded is! Map<String, Object?>) {
      throw const SyncRemoteException(
        SyncErrorKind.invalidData,
        'Firestore thumbnail response is not a JSON object',
      );
    }
    final Object? fieldsObj = decoded['fields'];
    if (fieldsObj is! Map<String, Object?>) {
      throw const SyncRemoteException(
        SyncErrorKind.invalidData,
        'Firestore thumbnail document is missing fields',
      );
    }

    final String docEntryId = _requireStringField(fieldsObj, 'entryId');
    final String docAttachmentId = _requireStringField(
      fieldsObj,
      'attachmentId',
    );
    final String mimeType = _requireStringField(fieldsObj, 'mimeType');
    if (!_allowedThumbnailMimeTypes.contains(mimeType)) {
      throw SyncRemoteException(
        SyncErrorKind.invalidData,
        'downloaded thumbnail has unsupported mimeType: $mimeType',
      );
    }
    final int updatedAtMs = _requireIntField(fieldsObj, 'updatedAtMs');
    final String base64Data = _requireBytesField(fieldsObj, 'data');

    final Uint8List bytes;
    try {
      bytes = base64Decode(base64Data);
    } on FormatException {
      throw const SyncRemoteException(
        SyncErrorKind.invalidData,
        'Firestore thumbnail contains invalid base64 bytes',
      );
    }

    if (bytes.isEmpty || bytes.length > maxThumbnailBytes) {
      throw SyncRemoteException(
        SyncErrorKind.invalidData,
        'downloaded thumbnail size ${bytes.length} is outside 1..$maxThumbnailBytes',
      );
    }

    return SyncThumbnail(
      entryId: docEntryId,
      attachmentId: docAttachmentId,
      bytes: bytes,
      mimeType: mimeType,
      updatedAtMs: updatedAtMs,
    );
  }

  static const Set<String> _allowedThumbnailMimeTypes = <String>{
    'image/jpeg',
    'image/png',
    'image/webp',
  };

  static final RegExp _invalidUidChars = RegExp(r'[\s/\\]');

  static bool _isValidUid(String uid) =>
      uid.isNotEmpty &&
      uid != '.' &&
      uid != '..' &&
      !uid.contains('..') &&
      !_invalidUidChars.hasMatch(uid);

  Future<_AuthorizedResponse> _sendAuthorized({
    required String method,
    required Uri Function(String uid) buildUri,
    String? body,
    String Function(String uid)? buildBody,
    bool allowNotFound = false,
    bool treatPreconditionAsConflict = false,
  }) async {
    SyncAuthCredentials? creds = await authProvider.getCredentials();
    if (creds == null || !_isValidUid(creds.uid) || creds.idToken.isEmpty) {
      throw const SyncRemoteException(
        SyncErrorKind.unauthorized,
        'No authenticated account session available for sync',
      );
    }

    for (int authAttempt = 0; authAttempt < 2; authAttempt++) {
      final Uri uri = buildUri(creds!.uid);
      final String? requestBody = buildBody != null
          ? buildBody(creds.uid)
          : body;
      final Map<String, String> headers = <String, String>{
        HttpHeaders.authorizationHeader: 'Bearer ${creds.idToken}',
        HttpHeaders.acceptHeader: 'application/json',
        if (requestBody != null)
          HttpHeaders.contentTypeHeader: 'application/json; charset=utf-8',
      };

      final FirestoreHttpResponse response = await _sendRaw(
        method: method,
        uri: uri,
        headers: headers,
        body: requestBody,
      );

      if (response.statusCode == 401 && authAttempt == 0) {
        final SyncAuthCredentials? refreshed = await authProvider
            .getCredentials(forceRefresh: true);
        if (refreshed == null ||
            !_isValidUid(refreshed.uid) ||
            refreshed.idToken.isEmpty) {
          throw const SyncRemoteException(
            SyncErrorKind.unauthorized,
            'Firestore authentication expired and could not be refreshed',
          );
        }
        creds = refreshed;
        continue;
      }

      if (allowNotFound && response.statusCode == 404) {
        return _AuthorizedResponse(uid: creds.uid, response: response);
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return _AuthorizedResponse(uid: creds.uid, response: response);
      }

      if (treatPreconditionAsConflict) {
        final String? grpcStatus = _grpcStatus(response);
        if (grpcStatus == 'FAILED_PRECONDITION' ||
            grpcStatus == 'ALREADY_EXISTS' ||
            grpcStatus == 'ABORTED' ||
            (grpcStatus == null &&
                (response.statusCode == 409 || response.statusCode == 412))) {
          throw const _PreconditionConflictException();
        }
      }

      throw _mapHttpError(response);
    }

    throw const SyncRemoteException(
      SyncErrorKind.unauthorized,
      'Firestore authentication failed',
    );
  }

  Future<FirestoreHttpResponse> _sendRaw({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? body,
  }) async {
    try {
      return await _transport.send(
        method: method,
        uri: uri,
        headers: headers,
        body: body,
        connectTimeout: connectTimeout,
        requestTimeout: requestTimeout,
        maxResponseBytes: maxResponseBytes,
      );
    } on SocketException catch (e) {
      throw SyncRemoteException(
        SyncErrorKind.offline,
        'network unavailable (${e.osError?.errorCode ?? 'socket'})',
      );
    } on HandshakeException {
      throw const SyncRemoteException(
        SyncErrorKind.offline,
        'TLS handshake failed',
      );
    } on TimeoutException {
      throw const SyncRemoteException(
        SyncErrorKind.timeout,
        'Firestore request timed out',
      );
    } on HttpException catch (e) {
      throw SyncRemoteException(
        SyncErrorKind.offline,
        'HTTP transport error: ${e.message}',
      );
    } on FormatException catch (e) {
      throw SyncRemoteException(SyncErrorKind.invalidData, e.message);
    }
  }

  static String? _grpcStatus(FirestoreHttpResponse response) {
    if (response.body.isEmpty) {
      return null;
    }
    try {
      final Object? raw = jsonDecode(response.body);
      if (raw is Map<String, Object?>) {
        final Object? err = raw['error'];
        if (err is Map<String, Object?> && err['status'] is String) {
          return err['status']! as String;
        }
      } else if (raw is List<Object?> &&
          raw.isNotEmpty &&
          raw.first is Map<String, Object?>) {
        final Map<String, Object?> first = raw.first! as Map<String, Object?>;
        final Object? err = first['error'];
        if (err is Map<String, Object?> && err['status'] is String) {
          return err['status']! as String;
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  static SyncRemoteException _mapHttpError(FirestoreHttpResponse response) {
    final String? grpcStatus = _grpcStatus(response);

    final int code = response.statusCode;
    final String label = grpcStatus ?? 'HTTP_$code';

    if (code == 401 ||
        code == 403 ||
        grpcStatus == 'UNAUTHENTICATED' ||
        grpcStatus == 'PERMISSION_DENIED') {
      return SyncRemoteException(
        SyncErrorKind.unauthorized,
        'Firestore unauthorized ($label)',
      );
    }
    if (code == 429 || grpcStatus == 'RESOURCE_EXHAUSTED') {
      return SyncRemoteException(
        SyncErrorKind.rateLimited,
        'Firestore rate limited ($label)',
        retryAfter: _parseRetryAfter(response.headers['retry-after']),
      );
    }
    if (code == 504 || grpcStatus == 'DEADLINE_EXCEEDED') {
      return SyncRemoteException(
        SyncErrorKind.timeout,
        'Firestore deadline exceeded ($label)',
      );
    }
    if (grpcStatus == 'FAILED_PRECONDITION') {
      return SyncRemoteException(
        SyncErrorKind.serverError,
        'Firestore precondition failed ($label)',
      );
    }
    if (code == 400 ||
        code == 422 ||
        grpcStatus == 'INVALID_ARGUMENT' ||
        grpcStatus == 'OUT_OF_RANGE') {
      return SyncRemoteException(
        SyncErrorKind.invalidData,
        'Firestore rejected request ($label)',
      );
    }
    if (code >= 500 ||
        code == 409 ||
        code == 412 ||
        grpcStatus == 'UNAVAILABLE' ||
        grpcStatus == 'INTERNAL' ||
        grpcStatus == 'ABORTED' ||
        grpcStatus == 'ALREADY_EXISTS') {
      return SyncRemoteException(
        SyncErrorKind.serverError,
        'Firestore server error ($label)',
      );
    }
    return SyncRemoteException(
      SyncErrorKind.unknown,
      'Firestore error ($label)',
    );
  }

  static void _validateRecordLimits(SyncRecord record) {
    if (record.id.isEmpty || record.id.length > maxRecordIdLength) {
      throw SyncRemoteException(
        SyncErrorKind.invalidData,
        'record ${record.collection.name}/${record.id} exceeds Firestore rule limit',
      );
    }
    if (record.sourceDeviceId != null &&
        record.sourceDeviceId!.length > maxSourceDeviceIdLength) {
      throw SyncRemoteException(
        SyncErrorKind.invalidData,
        'record ${record.collection.name}/${record.id} exceeds Firestore rule limit',
      );
    }
    if (!record.isDeleted) {
      final String encodedPayload = jsonEncode(record.payload);
      if (encodedPayload.isEmpty ||
          encodedPayload.length > maxPayloadJsonLength) {
        throw SyncRemoteException(
          SyncErrorKind.invalidData,
          'record ${record.collection.name}/${record.id} exceeds Firestore rule limit',
        );
      }
    }
  }

  static Duration? _parseRetryAfter(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    final int? seconds = int.tryParse(raw.trim());
    if (seconds != null && seconds > 0) {
      return Duration(seconds: seconds);
    }
    try {
      final DateTime target = HttpDate.parse(raw.trim()).toUtc();
      final Duration diff = target.difference(DateTime.now().toUtc());
      if (diff > Duration.zero) {
        return diff;
      }
    } on HttpException {
      return null;
    }
    return null;
  }

  static Map<String, Object?> _encodeSyncRecordFields(SyncRecord record) {
    final Map<String, Object?> fields = <String, Object?>{
      'collection': <String, Object?>{'stringValue': record.collection.name},
      'recordId': <String, Object?>{'stringValue': record.id},
      'updatedAtMs': <String, Object?>{
        'integerValue': record.updatedAtMs.toString(),
      },
      'schemaVersion': <String, Object?>{
        'integerValue': recordSchemaVersion.toString(),
      },
    };
    if (record.isDeleted) {
      fields['deletedAtMs'] = <String, Object?>{
        'integerValue': record.deletedAtMs!.toString(),
      };
    } else {
      fields['payloadJson'] = <String, Object?>{
        'stringValue': jsonEncode(record.payload),
      };
    }
    if (record.sourceDeviceId != null && record.sourceDeviceId!.isNotEmpty) {
      fields['sourceDeviceId'] = <String, Object?>{
        'stringValue': record.sourceDeviceId,
      };
    }
    return fields;
  }

  static _RemoteDocEntry _parseSyncDocument(Map<String, Object?> doc) {
    final Object? nameObj = doc['name'];
    if (nameObj is! String || nameObj.isEmpty) {
      throw const SyncRemoteException(
        SyncErrorKind.invalidData,
        'Firestore document is missing "name"',
      );
    }
    final Object? fieldsObj = doc['fields'];
    if (fieldsObj is! Map<String, Object?>) {
      throw const SyncRemoteException(
        SyncErrorKind.invalidData,
        'Firestore document is missing "fields"',
      );
    }

    final String collectionName = _requireStringField(fieldsObj, 'collection');
    SyncCollection? collection;
    for (final SyncCollection c in SyncCollection.values) {
      if (c.name == collectionName) {
        collection = c;
        break;
      }
    }
    if (collection == null) {
      throw SyncRemoteException(
        SyncErrorKind.invalidData,
        'unknown sync collection "$collectionName"',
      );
    }

    final String recordId = _requireStringField(fieldsObj, 'recordId');
    final int updatedAtMs = _requireIntField(fieldsObj, 'updatedAtMs');
    final int? deletedAtMs = _optionalIntField(fieldsObj, 'deletedAtMs');
    final String? sourceDeviceId = _optionalStringField(
      fieldsObj,
      'sourceDeviceId',
    );

    Map<String, Object?>? payload;
    if (deletedAtMs == null) {
      final String payloadJson = _requireStringField(fieldsObj, 'payloadJson');
      final Object? decodedPayload = _decodeJson(payloadJson);
      if (decodedPayload is! Map<String, Object?>) {
        throw const SyncRemoteException(
          SyncErrorKind.invalidData,
          'Firestore sync record payloadJson is not a JSON object',
        );
      }
      payload = decodedPayload;
    }

    final String? updateTime = doc['updateTime'] is String
        ? doc['updateTime']! as String
        : null;
    final int revisionMicros =
        _optionalTimestampMicros(fieldsObj, 'serverTime') ??
        _parseOptionalRfc3339Micros(updateTime) ??
        0;

    return _RemoteDocEntry(
      documentName: nameObj,
      updateTime: updateTime,
      revisionMicros: revisionMicros,
      record: SyncRecord(
        collection: collection,
        id: recordId,
        updatedAtMs: updatedAtMs,
        deletedAtMs: deletedAtMs,
        payload: payload,
        sourceDeviceId: sourceDeviceId,
        remoteRevision: revisionMicros > 0 ? revisionMicros : null,
      ),
    );
  }

  static Object? _decodeJson(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      throw const SyncRemoteException(
        SyncErrorKind.invalidData,
        'Firestore returned malformed JSON',
      );
    }
  }

  static String _requireStringField(Map<String, Object?> fields, String name) {
    final Object? field = fields[name];
    if (field is Map<String, Object?> && field['stringValue'] is String) {
      final String value = field['stringValue']! as String;
      if (value.isNotEmpty) {
        return value;
      }
    }
    throw SyncRemoteException(
      SyncErrorKind.invalidData,
      'Firestore document missing valid string field "$name"',
    );
  }

  static String? _optionalStringField(
    Map<String, Object?> fields,
    String name,
  ) {
    final Object? field = fields[name];
    if (field == null) {
      return null;
    }
    if (field is Map<String, Object?> && field['stringValue'] is String) {
      return field['stringValue']! as String;
    }
    throw SyncRemoteException(
      SyncErrorKind.invalidData,
      'Firestore document field "$name" is not a stringValue',
    );
  }

  static String _requireBytesField(Map<String, Object?> fields, String name) {
    final Object? field = fields[name];
    if (field is Map<String, Object?> && field['bytesValue'] is String) {
      return field['bytesValue']! as String;
    }
    throw SyncRemoteException(
      SyncErrorKind.invalidData,
      'Firestore document missing valid bytes field "$name"',
    );
  }

  static int _requireIntField(Map<String, Object?> fields, String name) {
    final int? parsed = _optionalIntField(fields, name);
    if (parsed == null) {
      throw SyncRemoteException(
        SyncErrorKind.invalidData,
        'Firestore document missing valid integer field "$name"',
      );
    }
    return parsed;
  }

  static int? _optionalIntField(Map<String, Object?> fields, String name) {
    final Object? field = fields[name];
    if (field == null) {
      return null;
    }
    if (field is Map<String, Object?>) {
      final Object? raw = field['integerValue'];
      if (raw is int) {
        return raw;
      }
      if (raw is String) {
        final int? parsed = int.tryParse(raw);
        if (parsed != null) {
          return parsed;
        }
      }
    }
    throw SyncRemoteException(
      SyncErrorKind.invalidData,
      'Firestore document field "$name" is not an integerValue',
    );
  }

  static int? _optionalTimestampMicros(
    Map<String, Object?> fields,
    String name,
  ) {
    final Object? field = fields[name];
    if (field == null) {
      return null;
    }
    if (field is Map<String, Object?> && field['timestampValue'] is String) {
      return _parseOptionalRfc3339Micros(field['timestampValue']! as String);
    }
    return null;
  }

  static int? _parseOptionalRfc3339Micros(Object? raw) {
    if (raw is! String || raw.isEmpty) {
      return null;
    }
    final DateTime? parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return null;
    }
    return parsed.toUtc().microsecondsSinceEpoch;
  }

  static String _microsToRfc3339(int micros) =>
      DateTime.fromMicrosecondsSinceEpoch(
        micros,
        isUtc: true,
      ).toIso8601String();

  static _ParsedCursor _parseCursor(String? cursor) {
    if (cursor == null || cursor.isEmpty) {
      return const _ParsedCursor(revisionMicros: 0);
    }
    final int sep = cursor.indexOf('|');
    if (sep == -1) {
      final int? micros = int.tryParse(cursor);
      if (micros == null || micros < 0) {
        throw SyncRemoteException(
          SyncErrorKind.invalidData,
          'invalid pull cursor "$cursor"',
        );
      }
      return _ParsedCursor(revisionMicros: micros);
    }
    final int? micros = int.tryParse(cursor.substring(0, sep));
    final String docName = cursor.substring(sep + 1);
    if (micros == null || micros < 0 || docName.isEmpty) {
      throw SyncRemoteException(
        SyncErrorKind.invalidData,
        'invalid pull page cursor "$cursor"',
      );
    }
    return _ParsedCursor(revisionMicros: micros, documentName: docName);
  }
}

class _AuthorizedResponse {
  const _AuthorizedResponse({required this.uid, required this.response});

  final String uid;
  final FirestoreHttpResponse response;
}

class _RemoteDocEntry {
  const _RemoteDocEntry({
    required this.documentName,
    required this.updateTime,
    required this.revisionMicros,
    required this.record,
  });

  final String documentName;
  final String? updateTime;
  final int revisionMicros;
  final SyncRecord record;
}

class _ParsedCursor {
  const _ParsedCursor({required this.revisionMicros, this.documentName});

  final int revisionMicros;
  final String? documentName;
}

class _PreconditionConflictException implements Exception {
  const _PreconditionConflictException();
}
