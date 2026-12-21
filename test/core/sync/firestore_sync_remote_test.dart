import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/account/account.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/journal/journal_entry.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/store/store.dart';
import 'package:star_note/core/sync/sync.dart';

class _FakeClock {
  _FakeClock(this.current);

  DateTime current;

  DateTime call() => current;

  void advance(Duration delta) {
    current = current.add(delta);
  }
}

class _StaticTokenProvider implements SyncAuthTokenProvider {
  _StaticTokenProvider({
    this.uid = 'user-123',
    this.token = 'id-token-v1',
    this.refreshedToken = 'id-token-v2',
  });

  String? uid;
  String? token;
  String? refreshedToken;
  int forceRefreshCount = 0;

  @override
  Future<SyncAuthCredentials?> getCredentials({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) {
      forceRefreshCount++;
      if (refreshedToken == null || uid == null) {
        return null;
      }
      token = refreshedToken;
      return SyncAuthCredentials(uid: uid!, idToken: refreshedToken!);
    }
    if (uid == null || token == null) {
      return null;
    }
    return SyncAuthCredentials(uid: uid!, idToken: token!);
  }
}

class _RecordedRequest {
  const _RecordedRequest({
    required this.method,
    required this.uri,
    required this.headers,
    this.body,
  });

  final String method;
  final Uri uri;
  final Map<String, String> headers;
  final String? body;
}

class _ScriptedTransport implements FirestoreHttpTransport {
  _ScriptedTransport(this._handler);

  final FutureOr<FirestoreHttpResponse> Function(_RecordedRequest request)
  _handler;
  final List<_RecordedRequest> requests = <_RecordedRequest>[];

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
    final _RecordedRequest req = _RecordedRequest(
      method: method,
      uri: uri,
      headers: Map<String, String>.unmodifiable(headers),
      body: body,
    );
    requests.add(req);
    return await _handler(req);
  }
}

/// Faithful in-memory simulation of the Cloud Firestore REST API v1 endpoints
/// used by [FirestoreSyncRemote]:
/// - `POST .../users/{uid}:runQuery`
/// - `POST .../documents:batchGet`
/// - `POST .../documents:commit` (with `REQUEST_TIME` and `currentDocument`)
/// - `PATCH .../users/{uid}/sync_thumbnails/{docId}`
/// - `GET .../users/{uid}/sync_thumbnails/{docId}`
class _FakeFirestoreServer implements FirestoreHttpTransport {
  _FakeFirestoreServer({DateTime? initialServerTime})
    : _serverTime = initialServerTime ?? DateTime.utc(2026, 12, 21, 12);

  DateTime _serverTime;
  final Map<String, Map<String, Object?>> documents =
      <String, Map<String, Object?>>{};
  final List<_RecordedRequest> requests = <_RecordedRequest>[];

  String? requiredBearerToken;
  int commitConflictOnceCount = 0;
  bool freezeServerTime = false;

  DateTime _tickServerTime() {
    if (!freezeServerTime) {
      _serverTime = _serverTime.add(const Duration(milliseconds: 10));
    }
    return _serverTime;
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
    final _RecordedRequest req = _RecordedRequest(
      method: method,
      uri: uri,
      headers: Map<String, String>.unmodifiable(headers),
      body: body,
    );
    requests.add(req);

    if (requiredBearerToken != null &&
        headers[HttpHeaders.authorizationHeader] !=
            'Bearer $requiredBearerToken') {
      return FirestoreHttpResponse(
        statusCode: 401,
        headers: const <String, String>{},
        body: jsonEncode(<String, Object?>{
          'error': <String, Object?>{
            'code': 401,
            'status': 'UNAUTHENTICATED',
            'message': 'Invalid auth token',
          },
        }),
      );
    }

    final String path = uri.path;
    if (method == 'POST' && path.endsWith(':runQuery')) {
      return _handleRunQuery(path, body ?? '{}');
    }
    if (method == 'POST' && path.endsWith(':batchGet')) {
      return _handleBatchGet(body ?? '{}');
    }
    if (method == 'POST' && path.endsWith(':commit')) {
      return _handleCommit(body ?? '{}');
    }
    if (method == 'PATCH' && path.contains('/sync_thumbnails/')) {
      return _handlePatchThumbnail(path, body ?? '{}');
    }
    if (method == 'GET' && path.contains('/sync_thumbnails/')) {
      return _handleGetThumbnail(path);
    }

    return const FirestoreHttpResponse(
      statusCode: 404,
      headers: <String, String>{},
      body: '{"error":{"code":404,"status":"NOT_FOUND"}}',
    );
  }

  String _docNameFromPath(String path) {
    const String prefix = '/v1/';
    return path.startsWith(prefix) ? path.substring(prefix.length) : path;
  }

  FirestoreHttpResponse _handleRunQuery(String path, String body) {
    final Map<String, Object?> reqJson =
        jsonDecode(body) as Map<String, Object?>;
    final Map<String, Object?> query =
        reqJson['structuredQuery']! as Map<String, Object?>;
    final String userRoot = _docNameFromPath(
      path.substring(0, path.length - ':runQuery'.length),
    );
    final String collectionPrefix =
        '$userRoot/${FirestoreSyncRemote.syncRecordsCollection}/';

    List<Map<String, Object?>> matched = <Map<String, Object?>>[
      for (final MapEntry<String, Map<String, Object?>> entry
          in documents.entries)
        if (entry.key.startsWith(collectionPrefix)) entry.value,
    ];

    // Sort by (serverTime ASC, __name__ ASC).
    matched.sort((Map<String, Object?> a, Map<String, Object?> b) {
      final int ta = _docServerTimeMicros(a);
      final int tb = _docServerTimeMicros(b);
      final int cmp = ta.compareTo(tb);
      if (cmp != 0) {
        return cmp;
      }
      return (a['name']! as String).compareTo(b['name']! as String);
    });

    final Object? whereObj = query['where'];
    if (whereObj is Map<String, Object?>) {
      final Map<String, Object?> filter =
          whereObj['fieldFilter']! as Map<String, Object?>;
      final Map<String, Object?> val = filter['value']! as Map<String, Object?>;
      final int threshold = DateTime.parse(val['timestampValue']! as String)
          .toUtc()
          .microsecondsSinceEpoch;
      matched = matched
          .where(
            (Map<String, Object?> doc) => _docServerTimeMicros(doc) > threshold,
          )
          .toList();
    }

    final Object? startAtObj = query['startAt'];
    if (startAtObj is Map<String, Object?>) {
      final List<Object?> values = startAtObj['values']! as List<Object?>;
      final int cursorTime = DateTime.parse(
        (values[0]! as Map<String, Object?>)['timestampValue']! as String,
      ).toUtc().microsecondsSinceEpoch;
      final String cursorName =
          (values[1]! as Map<String, Object?>)['referenceValue']! as String;
      final bool before = startAtObj['before'] == true;
      matched = matched.where((Map<String, Object?> doc) {
        final int t = _docServerTimeMicros(doc);
        final String name = doc['name']! as String;
        final int cmp = t != cursorTime
            ? t.compareTo(cursorTime)
            : name.compareTo(cursorName);
        return before ? cmp >= 0 : cmp > 0;
      }).toList();
    }

    final int? limit = query['limit'] as int?;
    if (limit != null && matched.length > limit) {
      matched = matched.sublist(0, limit);
    }

    final List<Map<String, Object?>> responseItems = matched.isEmpty
        ? <Map<String, Object?>>[
            <String, Object?>{'readTime': _serverTime.toIso8601String()},
          ]
        : <Map<String, Object?>>[
            for (final Map<String, Object?> doc in matched)
              <String, Object?>{
                'document': doc,
                'readTime': _serverTime.toIso8601String(),
              },
          ];

    return FirestoreHttpResponse(
      statusCode: 200,
      headers: const <String, String>{},
      body: jsonEncode(responseItems),
    );
  }

  FirestoreHttpResponse _handleBatchGet(String body) {
    final Map<String, Object?> reqJson =
        jsonDecode(body) as Map<String, Object?>;
    final List<Object?> docNames = reqJson['documents']! as List<Object?>;
    final List<Map<String, Object?>> results = <Map<String, Object?>>[];
    for (final Object? rawName in docNames) {
      final String name = rawName! as String;
      final Map<String, Object?>? existing = documents[name];
      if (existing != null) {
        results.add(<String, Object?>{'found': existing});
      } else {
        results.add(<String, Object?>{'missing': name});
      }
    }
    return FirestoreHttpResponse(
      statusCode: 200,
      headers: const <String, String>{},
      body: jsonEncode(results),
    );
  }

  FirestoreHttpResponse _handleCommit(String body) {
    if (commitConflictOnceCount > 0) {
      commitConflictOnceCount--;
      return FirestoreHttpResponse(
        statusCode: 409,
        headers: const <String, String>{},
        body: jsonEncode(<String, Object?>{
          'error': <String, Object?>{
            'code': 409,
            'status': 'ABORTED',
            'message': 'Concurrent modification',
          },
        }),
      );
    }

    final Map<String, Object?> reqJson =
        jsonDecode(body) as Map<String, Object?>;
    final List<Object?> writes = reqJson['writes']! as List<Object?>;

    // Validate preconditions before mutating.
    for (final Object? rawWrite in writes) {
      final Map<String, Object?> write = rawWrite! as Map<String, Object?>;
      final Map<String, Object?> update =
          write['update']! as Map<String, Object?>;
      final String name = update['name']! as String;
      final Map<String, Object?>? existing = documents[name];
      final Object? precondition = write['currentDocument'];
      if (precondition is Map<String, Object?>) {
        if (precondition['exists'] == false && existing != null) {
          return FirestoreHttpResponse(
            statusCode: 409,
            headers: const <String, String>{},
            body: jsonEncode(<String, Object?>{
              'error': <String, Object?>{
                'code': 409,
                'status': 'ALREADY_EXISTS',
                'message': 'Document already exists: $name',
              },
            }),
          );
        }
        if (precondition['updateTime'] is String &&
            (existing == null ||
                existing['updateTime'] != precondition['updateTime'])) {
          return FirestoreHttpResponse(
            statusCode: 400,
            headers: const <String, String>{},
            body: jsonEncode(<String, Object?>{
              'error': <String, Object?>{
                'code': 400,
                'status': 'FAILED_PRECONDITION',
                'message': 'the stored version does not match the required base version',
              },
            }),
          );
        }
      }
    }

    final String commitTimeIso = _tickServerTime().toIso8601String();
    final List<Map<String, Object?>> writeResults = <Map<String, Object?>>[];

    for (final Object? rawWrite in writes) {
      final Map<String, Object?> write = rawWrite! as Map<String, Object?>;
      final Map<String, Object?> update =
          write['update']! as Map<String, Object?>;
      final String name = update['name']! as String;
      final Map<String, Object?> fields = Map<String, Object?>.from(
        update['fields']! as Map<String, Object?>,
      );

      final Object? transforms = write['updateTransforms'];
      if (transforms is List<Object?>) {
        for (final Object? t in transforms) {
          if (t is Map<String, Object?> &&
              t['setToServerValue'] == 'REQUEST_TIME') {
            fields[t['fieldPath']! as String] = <String, Object?>{
              'timestampValue': commitTimeIso,
            };
          }
        }
      }

      documents[name] = <String, Object?>{
        'name': name,
        'fields': fields,
        'updateTime': commitTimeIso,
      };
      writeResults.add(<String, Object?>{'updateTime': commitTimeIso});
    }

    return FirestoreHttpResponse(
      statusCode: 200,
      headers: const <String, String>{},
      body: jsonEncode(<String, Object?>{
        'commitTime': commitTimeIso,
        'writeResults': writeResults,
      }),
    );
  }

  FirestoreHttpResponse _handlePatchThumbnail(String path, String body) {
    final String name = _docNameFromPath(path);
    final Map<String, Object?> reqJson =
        jsonDecode(body) as Map<String, Object?>;
    final String nowIso = _tickServerTime().toIso8601String();
    final Map<String, Object?> doc = <String, Object?>{
      'name': name,
      'fields': reqJson['fields'],
      'updateTime': nowIso,
    };
    documents[name] = doc;
    return FirestoreHttpResponse(
      statusCode: 200,
      headers: const <String, String>{},
      body: jsonEncode(doc),
    );
  }

  FirestoreHttpResponse _handleGetThumbnail(String path) {
    final String name = _docNameFromPath(path);
    final Map<String, Object?>? doc = documents[name];
    if (doc == null) {
      return const FirestoreHttpResponse(
        statusCode: 404,
        headers: <String, String>{},
        body: '{"error":{"code":404,"status":"NOT_FOUND"}}',
      );
    }
    return FirestoreHttpResponse(
      statusCode: 200,
      headers: const <String, String>{},
      body: jsonEncode(doc),
    );
  }

  static int _docServerTimeMicros(Map<String, Object?> doc) {
    final Map<String, Object?> fields = doc['fields']! as Map<String, Object?>;
    final Map<String, Object?> st =
        fields['serverTime']! as Map<String, Object?>;
    return DateTime.parse(st['timestampValue']! as String)
        .toUtc()
        .microsecondsSinceEpoch;
  }
}

class _MemoryThumbnailStore implements SyncThumbnailStore {
  final Map<String, Uint8List> localFiles = <String, Uint8List>{};
  final Map<String, SyncThumbnail> downloaded = <String, SyncThumbnail>{};

  @override
  Future<bool> hasLocalThumbnail({
    required String entryId,
    required String attachmentId,
  }) async => downloaded.containsKey('$entryId/$attachmentId');

  @override
  Future<SyncThumbnail?> readLocalThumbnail({
    required String entryId,
    required String attachmentId,
    required String localPath,
    required int maxBytes,
  }) async {
    final Uint8List? bytes = localFiles[localPath];
    if (bytes == null) {
      return null;
    }
    return SyncThumbnail(
      entryId: entryId,
      attachmentId: attachmentId,
      bytes: bytes,
      mimeType: 'image/jpeg',
      updatedAtMs: 1000,
    );
  }

  @override
  Future<String?> writeRemoteThumbnail(SyncThumbnail thumbnail) async {
    final String key = '${thumbnail.entryId}/${thumbnail.attachmentId}';
    downloaded[key] = thumbnail;
    return 'thumb_cache/$key.jpg';
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('FirestoreSyncRemote security and ID encoding', () {
    test('SyncAuthCredentials.toString redacts idToken', () {
      const SyncAuthCredentials creds = SyncAuthCredentials(
        uid: 'u1',
        idToken: 'super-secret-jwt-token',
      );
      expect(creds.toString(), contains('u1'));
      expect(creds.toString(), isNot(contains('super-secret-jwt-token')));
    });

    test('DartIoFirestoreTransport rejects non-https and userInfo URIs', () {
      expect(
        () => DartIoFirestoreTransport.assertSecureHttpsUri(
          Uri.parse('http://firestore.googleapis.com/v1'),
        ),
        throwsA(isA<HttpException>()),
      );
      expect(
        () => DartIoFirestoreTransport.assertSecureHttpsUri(
          Uri.parse('https://user:pass@firestore.googleapis.com/v1'),
        ),
        throwsA(isA<HttpException>()),
      );
      expect(
        () => DartIoFirestoreTransport.assertSecureHttpsUri(
          Uri.parse('https:///v1'),
        ),
        throwsA(isA<HttpException>()),
      );
      expect(
        () => DartIoFirestoreTransport.assertSecureHttpsUri(
          FirestoreSyncRemote.defaultFirestoreBaseUri,
        ),
        returnsNormally,
      );
    });

    test(
      'recordDocumentId and thumbnailDocumentId are URL-safe and unique',
      () {
        final String idA = FirestoreSyncRemote.recordDocumentId(
          const SyncRecordKey(SyncCollection.sites, 'a/b:c?d#e ../合歡山'),
        );
        final String idB = FirestoreSyncRemote.recordDocumentId(
          const SyncRecordKey(SyncCollection.equipment, 'a/b:c?d#e ../合歡山'),
        );
        final RegExp safe = RegExp(r'^[A-Za-z0-9_-]+$');
        expect(safe.hasMatch(idA), isTrue);
        expect(safe.hasMatch(idB), isTrue);
        expect(idA, isNot(idB));

        final String t1 = FirestoreSyncRemote.thumbnailDocumentId(
          entryId: 'a_b',
          attachmentId: 'c',
        );
        final String t2 = FirestoreSyncRemote.thumbnailDocumentId(
          entryId: 'a',
          attachmentId: 'b_c',
        );
        expect(safe.hasMatch(t1), isTrue);
        expect(safe.hasMatch(t2), isTrue);
        expect(t1, isNot(t2));
      },
    );
  });

  group('FirestoreSyncRemote auth and token refresh', () {
    test(
      'throws unauthorized without calling transport when signed out',
      () async {
        final _StaticTokenProvider auth = _StaticTokenProvider(
          uid: null,
          token: null,
        );
        final _FakeFirestoreServer server = _FakeFirestoreServer();
        final FirestoreSyncRemote remote = FirestoreSyncRemote(
          projectId: 'star-note-test',
          authProvider: auth,
          transport: server,
        );

        await expectLater(
          () => remote.pull(limit: 50),
          throwsA(
            isA<SyncRemoteException>().having(
              (SyncRemoteException e) => e.kind,
              'kind',
              SyncErrorKind.unauthorized,
            ),
          ),
        );
        expect(server.requests, isEmpty);
      },
    );

    test(
      'automatically forces token refresh and retries once on HTTP 401',
      () async {
        final _StaticTokenProvider auth = _StaticTokenProvider(
          token: 'expired-token',
          refreshedToken: 'fresh-token',
        );
        final _FakeFirestoreServer server = _FakeFirestoreServer()
          ..requiredBearerToken = 'fresh-token';
        final FirestoreSyncRemote remote = FirestoreSyncRemote(
          projectId: 'star-note-test',
          authProvider: auth,
          transport: server,
        );

        final SyncPullPage page = await remote.pull(limit: 50);
        expect(page.records, isEmpty);
        expect(auth.forceRefreshCount, 1);
        expect(server.requests.length, 2);
        expect(
          server.requests[0].headers[HttpHeaders.authorizationHeader],
          'Bearer expired-token',
        );
        expect(
          server.requests[1].headers[HttpHeaders.authorizationHeader],
          'Bearer fresh-token',
        );
      },
    );

    test(
      'AccountServiceTokenProvider refreshes expired session and notifies',
      () async {
        final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 21, 10));
        final MemoryAccountService accountService = MemoryAccountService(
          nowUtc: clock.call,
        );
        final AccountResult<AuthSession> signUp = await accountService
            .signUpWithEmail(email: 'obs@example.com', password: 'password123');
        AuthSession current = (signUp as AccountSuccess<AuthSession>).value;
        AuthSession? updatedCallback;

        final AccountServiceTokenProvider provider =
            AccountServiceTokenProvider(
              accountService: accountService,
              readSession: () => current,
              onSessionUpdated: (AuthSession s) {
                updatedCallback = s;
                current = s;
              },
              nowUtc: clock.call,
            );

        // Fresh token returned directly without refresh.
        final SyncAuthCredentials? c1 = await provider.getCredentials();
        expect(c1?.idToken, current.idToken);
        expect(updatedCallback, isNull);

        // Advance past expiry -> auto refreshes.
        final String oldToken = current.idToken;
        clock.advance(const Duration(hours: 2));
        final SyncAuthCredentials? c2 = await provider.getCredentials();
        expect(c2, isNotNull);
        expect(c2!.idToken, isNot(oldToken));
        expect(updatedCallback?.idToken, c2.idToken);
      },
    );
  });

  group('FirestoreSyncRemote pull, push, LWW, and thumbnails', () {
    test('paginates pull including same-microsecond serverTime tie', () async {
      final _FakeFirestoreServer server = _FakeFirestoreServer()
        ..freezeServerTime = true;
      final FirestoreSyncRemote remote = FirestoreSyncRemote(
        projectId: 'star-note-test',
        authProvider: _StaticTokenProvider(),
        transport: server,
      );

      final List<SyncRecord> batch = <SyncRecord>[
        for (int i = 0; i < 5; i++)
          SyncRecord(
            collection: SyncCollection.sites,
            id: 'site-$i',
            updatedAtMs: 1000 + i,
            payload: <String, Object?>{'name': 'Site $i'},
            sourceDeviceId: 'dev-a',
          ),
      ];
      final SyncPushOutcome pushed = await remote.push(batch);
      expect(pushed.accepted.length, 5);

      final List<String> pulledIds = <String>[];
      String? cursor;
      int pages = 0;
      while (true) {
        final SyncPullPage page = await remote.pull(limit: 2, cursor: cursor);
        pages++;
        for (final SyncRecord r in page.records) {
          pulledIds.add(r.id);
        }
        if (page.nextCursor == null) {
          cursor = page.latestRevision.toString();
          break;
        }
        cursor = page.nextCursor;
      }

      expect(pages, 3);
      expect(pulledIds.toSet(), <String>{
        'site-0',
        'site-1',
        'site-2',
        'site-3',
        'site-4',
      });

      // Subsequent incremental pull after completed cursor returns empty.
      final SyncPullPage emptyPage = await remote.pull(
        limit: 10,
        cursor: cursor,
      );
      expect(emptyPage.records, isEmpty);
      expect(emptyPage.nextCursor, isNull);
    });

    test('push rejects stale records with remote winner and skips identical writes', () async {
      final _FakeFirestoreServer server = _FakeFirestoreServer();
      final FirestoreSyncRemote remote = FirestoreSyncRemote(
        projectId: 'star-note-test',
        authProvider: _StaticTokenProvider(),
        transport: server,
      );

      final SyncRecord v2 = SyncRecord(
        collection: SyncCollection.sites,
        id: 'site-1',
        updatedAtMs: 2000,
        payload: <String, Object?>{'name': 'Newer Remote'},
        sourceDeviceId: 'dev-b',
      );
      await remote.push(<SyncRecord>[v2]);
      final int requestsBefore = server.requests.length;

      // Pushing identical record skips commit (only batchGet).
      final SyncPushOutcome noop = await remote.push(<SyncRecord>[v2]);
      expect(noop.accepted.length, 1);
      expect(noop.rejectedWithRemote, isEmpty);
      expect(server.requests.length, requestsBefore + 1);
      expect(server.requests.last.uri.path, endsWith(':batchGet'));

      // Pushing older record returns remote in rejectedWithRemote and does not commit.
      final SyncRecord stale = SyncRecord(
        collection: SyncCollection.sites,
        id: 'site-1',
        updatedAtMs: 1500,
        payload: <String, Object?>{'name': 'Stale Local'},
        sourceDeviceId: 'dev-a',
      );
      final SyncPushOutcome outcome = await remote.push(<SyncRecord>[stale]);
      expect(outcome.accepted, isEmpty);
      expect(outcome.rejectedWithRemote.length, 1);
      expect(
        outcome.rejectedWithRemote.single.payload?['name'],
        'Newer Remote',
      );
    });

    test('push retries on HTTP 409 commit conflict and succeeds', () async {
      final _FakeFirestoreServer server = _FakeFirestoreServer()
        ..commitConflictOnceCount = 1;
      final FirestoreSyncRemote remote = FirestoreSyncRemote(
        projectId: 'star-note-test',
        authProvider: _StaticTokenProvider(),
        transport: server,
      );

      final SyncRecord rec = SyncRecord(
        collection: SyncCollection.equipment,
        id: 'eq-1',
        updatedAtMs: 5000,
        payload: <String, Object?>{'name': '80mm Refractor'},
      );
      final SyncPushOutcome outcome = await remote.push(<SyncRecord>[rec]);
      expect(outcome.accepted.length, 1);
      expect(outcome.accepted.single.remoteRevision, isNotNull);
    });

    test('push deduplicates repeated keys and resolves mid-flight HTTP 400 FAILED_PRECONDITION', () async {
      final _FakeFirestoreServer server = _FakeFirestoreServer();
      final FirestoreSyncRemote remote = FirestoreSyncRemote(
        projectId: 'star-note-test',
        authProvider: _StaticTokenProvider(),
        transport: server,
      );

      // Duplicate keys in a single batch keep the LWW winner.
      final SyncPushOutcome dedup = await remote.push(<SyncRecord>[
        SyncRecord(
          collection: SyncCollection.sites,
          id: 'dup-1',
          updatedAtMs: 1000,
          payload: <String, Object?>{'name': 'Old'},
        ),
        SyncRecord(
          collection: SyncCollection.sites,
          id: 'dup-1',
          updatedAtMs: 2000,
          payload: <String, Object?>{'name': 'New'},
        ),
      ]);
      expect(dedup.accepted.length, 1);
      expect(dedup.accepted.single.payload?['name'], 'New');

      // Simulate mid-flight contention on an existing doc: both devices read
      // the same updateTime, another device commits first, so our commit
      // receives HTTP 400 FAILED_PRECONDITION; retry re-runs batchGet and
      // converges to the remote LWW winner.
      int commitSeen = 0;
      int failedPreconditionStatus = 0;
      final FirestoreSyncRemote racingRemote = FirestoreSyncRemote(
        projectId: 'star-note-test',
        authProvider: _StaticTokenProvider(),
        transport: _ScriptedTransport((_RecordedRequest req) async {
          if (req.uri.path.endsWith(':commit') && commitSeen == 0) {
            commitSeen++;
            // Another device writes a newer version before our commit lands.
            await remote.push(<SyncRecord>[
              SyncRecord(
                collection: SyncCollection.sites,
                id: 'dup-1',
                updatedAtMs: 5000,
                payload: <String, Object?>{'name': 'Concurrent Remote Winner'},
                sourceDeviceId: 'dev-other',
              ),
            ]);
          }
          final FirestoreHttpResponse resp = await server.send(
            method: req.method,
            uri: req.uri,
            headers: req.headers,
            connectTimeout: const Duration(seconds: 5),
            requestTimeout: const Duration(seconds: 5),
            maxResponseBytes: 1024 * 1024,
            body: req.body,
          );
          if (req.uri.path.endsWith(':commit') && resp.statusCode == 400) {
            failedPreconditionStatus = resp.statusCode;
          }
          return resp;
        }),
      );

      final SyncPushOutcome raceOutcome = await racingRemote.push(<SyncRecord>[
        SyncRecord(
          collection: SyncCollection.sites,
          id: 'dup-1',
          updatedAtMs: 3000,
          payload: <String, Object?>{'name': 'Stale Local Race'},
          sourceDeviceId: 'dev-local',
        ),
      ]);
      expect(failedPreconditionStatus, 400);
      expect(raceOutcome.accepted, isEmpty);
      expect(raceOutcome.rejectedWithRemote.length, 1);
      expect(
        raceOutcome.rejectedWithRemote.single.payload?['name'],
        'Concurrent Remote Winner',
      );
    });

    test('push retries HTTP 400 FAILED_PRECONDITION and wins LWW when local is newer', () async {
      final _FakeFirestoreServer server = _FakeFirestoreServer();
      final FirestoreSyncRemote otherDevice = FirestoreSyncRemote(
        projectId: 'star-note-test',
        authProvider: _StaticTokenProvider(),
        transport: server,
      );

      await otherDevice.push(<SyncRecord>[
        SyncRecord(
          collection: SyncCollection.sites,
          id: 'race-win',
          updatedAtMs: 1000,
          payload: <String, Object?>{'name': 'v1'},
          sourceDeviceId: 'dev-a',
        ),
      ]);

      int batchGetCount = 0;
      int commitCount = 0;
      int observed400Count = 0;
      final FirestoreSyncRemote localDevice = FirestoreSyncRemote(
        projectId: 'star-note-test',
        authProvider: _StaticTokenProvider(),
        transport: _ScriptedTransport((_RecordedRequest req) async {
          if (req.uri.path.endsWith(':batchGet')) {
            batchGetCount++;
          }
          if (req.uri.path.endsWith(':commit')) {
            commitCount++;
            if (commitCount == 1) {
              // Other device commits an intermediate version before our commit.
              await otherDevice.push(<SyncRecord>[
                SyncRecord(
                  collection: SyncCollection.sites,
                  id: 'race-win',
                  updatedAtMs: 2000,
                  payload: <String, Object?>{'name': 'v2-other'},
                  sourceDeviceId: 'dev-b',
                ),
              ]);
            }
          }
          final FirestoreHttpResponse resp = await server.send(
            method: req.method,
            uri: req.uri,
            headers: req.headers,
            connectTimeout: const Duration(seconds: 5),
            requestTimeout: const Duration(seconds: 5),
            maxResponseBytes: 1024 * 1024,
            body: req.body,
          );
          if (req.uri.path.endsWith(':commit') && resp.statusCode == 400) {
            observed400Count++;
          }
          return resp;
        }),
      );

      final SyncPushOutcome outcome = await localDevice.push(<SyncRecord>[
        SyncRecord(
          collection: SyncCollection.sites,
          id: 'race-win',
          updatedAtMs: 3000,
          payload: <String, Object?>{'name': 'v3-local-winner'},
          sourceDeviceId: 'dev-a',
        ),
      ]);
      expect(observed400Count, 1);
      expect(batchGetCount, 2);
      expect(commitCount, 2);
      expect(outcome.rejectedWithRemote, isEmpty);
      expect(outcome.accepted.length, 1);
      expect(outcome.accepted.single.payload?['name'], 'v3-local-winner');
    });

    test(
      'push retries HTTP 409 ALREADY_EXISTS when creating concurrently',
      () async {
        final _FakeFirestoreServer server = _FakeFirestoreServer();
        final FirestoreSyncRemote otherDevice = FirestoreSyncRemote(
          projectId: 'star-note-test',
          authProvider: _StaticTokenProvider(),
          transport: server,
        );

        int commitCount = 0;
        int observed409Count = 0;
        final FirestoreSyncRemote localDevice = FirestoreSyncRemote(
          projectId: 'star-note-test',
          authProvider: _StaticTokenProvider(),
          transport: _ScriptedTransport((_RecordedRequest req) async {
            if (req.uri.path.endsWith(':commit')) {
              commitCount++;
              if (commitCount == 1) {
                await otherDevice.push(<SyncRecord>[
                  SyncRecord(
                    collection: SyncCollection.sites,
                    id: 'brand-new',
                    updatedAtMs: 4000,
                    payload: <String, Object?>{'name': 'Created By Other'},
                    sourceDeviceId: 'dev-b',
                  ),
                ]);
              }
            }
            final FirestoreHttpResponse resp = await server.send(
              method: req.method,
              uri: req.uri,
              headers: req.headers,
              connectTimeout: const Duration(seconds: 5),
              requestTimeout: const Duration(seconds: 5),
              maxResponseBytes: 1024 * 1024,
              body: req.body,
            );
            if (req.uri.path.endsWith(':commit') && resp.statusCode == 409) {
              observed409Count++;
            }
            return resp;
          }),
        );

        final SyncPushOutcome outcome = await localDevice.push(<SyncRecord>[
          SyncRecord(
            collection: SyncCollection.sites,
            id: 'brand-new',
            updatedAtMs: 3000,
            payload: <String, Object?>{'name': 'Created By Local'},
            sourceDeviceId: 'dev-a',
          ),
        ]);
        expect(observed409Count, 1);
        expect(outcome.accepted, isEmpty);
        expect(outcome.rejectedWithRemote.length, 1);
        expect(
          outcome.rejectedWithRemote.single.payload?['name'],
          'Created By Other',
        );
      },
    );

    test(
      'push rejects records exceeding Firestore rule size limits before commit',
      () async {
        final _FakeFirestoreServer server = _FakeFirestoreServer();
        final FirestoreSyncRemote remote = FirestoreSyncRemote(
          projectId: 'star-note-test',
          authProvider: _StaticTokenProvider(),
          transport: server,
        );

        // Oversized payloadJson (> 262144 chars).
        final SyncRecord hugePayload = SyncRecord(
          collection: SyncCollection.journalEntries,
          id: 'j-huge',
          updatedAtMs: 1000,
          payload: <String, Object?>{
            'notes': 'x' * (FirestoreSyncRemote.maxPayloadJsonLength + 1),
          },
        );
        await expectLater(
          () => remote.push(<SyncRecord>[hugePayload]),
          throwsA(
            isA<SyncRemoteException>()
                .having(
                  (SyncRemoteException e) => e.kind,
                  'kind',
                  SyncErrorKind.invalidData,
                )
                .having(
                  (SyncRemoteException e) => e.message,
                  'message',
                  contains('journalEntries/j-huge'),
                ),
          ),
        );
        expect(server.requests, isEmpty);

        // Oversized recordId (> 256 chars).
        final SyncRecord hugeId = SyncRecord(
          collection: SyncCollection.sites,
          id: 's' * (FirestoreSyncRemote.maxRecordIdLength + 1),
          updatedAtMs: 1000,
          payload: <String, Object?>{'name': 'Too Long ID'},
        );
        await expectLater(
          () => remote.push(<SyncRecord>[hugeId]),
          throwsA(
            isA<SyncRemoteException>().having(
              (SyncRemoteException e) => e.kind,
              'kind',
              SyncErrorKind.invalidData,
            ),
          ),
        );
        expect(server.requests, isEmpty);

        // Oversized sourceDeviceId (> 128 chars).
        final SyncRecord hugeDeviceId = SyncRecord(
          collection: SyncCollection.sites,
          id: 'site-ok',
          updatedAtMs: 1000,
          payload: <String, Object?>{'name': 'OK'},
          sourceDeviceId:
              'd' * (FirestoreSyncRemote.maxSourceDeviceIdLength + 1),
        );
        await expectLater(
          () => remote.push(<SyncRecord>[hugeDeviceId]),
          throwsA(
            isA<SyncRemoteException>().having(
              (SyncRemoteException e) => e.kind,
              'kind',
              SyncErrorKind.invalidData,
            ),
          ),
        );
        expect(server.requests, isEmpty);

        // Exact boundary values succeed.
        final SyncRecord boundary = SyncRecord(
          collection: SyncCollection.sites,
          id: 's' * FirestoreSyncRemote.maxRecordIdLength,
          updatedAtMs: 1000,
          payload: <String, Object?>{'name': 'Boundary'},
          sourceDeviceId: 'd' * FirestoreSyncRemote.maxSourceDeviceIdLength,
        );
        final SyncPushOutcome ok = await remote.push(<SyncRecord>[boundary]);
        expect(ok.accepted.length, 1);
      },
    );

    test('rejects invalid uid containing path traversal characters', () async {
      final _FakeFirestoreServer server = _FakeFirestoreServer();
      final FirestoreSyncRemote remote = FirestoreSyncRemote(
        projectId: 'star-note-test',
        authProvider: _StaticTokenProvider(uid: '../other-user'),
        transport: server,
      );

      await expectLater(
        () => remote.pull(limit: 10),
        throwsA(
          isA<SyncRemoteException>().having(
            (SyncRemoteException e) => e.kind,
            'kind',
            SyncErrorKind.unauthorized,
          ),
        ),
      );
      expect(server.requests, isEmpty);
    });

    test('defensively ignores local.* preferences on push', () async {
      final _FakeFirestoreServer server = _FakeFirestoreServer();
      final FirestoreSyncRemote remote = FirestoreSyncRemote(
        projectId: 'star-note-test',
        authProvider: _StaticTokenProvider(),
        transport: server,
      );

      final SyncPushOutcome outcome = await remote.push(<SyncRecord>[
        SyncRecord(
          collection: SyncCollection.preferences,
          id: 'local.sync.cursor',
          updatedAtMs: 1000,
          payload: <String, Object?>{'value': '123'},
        ),
      ]);
      expect(outcome.accepted, isEmpty);
      expect(server.requests, isEmpty);
    });

    test(
      'thumbnail upload/download enforces 64 KiB cap and handles 404',
      () async {
        final _FakeFirestoreServer server = _FakeFirestoreServer();
        final FirestoreSyncRemote remote = FirestoreSyncRemote(
          projectId: 'star-note-test',
          authProvider: _StaticTokenProvider(),
          transport: server,
        );

        // Missing thumbnail returns null.
        expect(
          await remote.downloadThumbnail(entryId: 'e1', attachmentId: 'a1'),
          isNull,
        );

        // Oversized thumbnail rejected before network call.
        final int requestsBefore = server.requests.length;
        final SyncThumbnail tooBig = SyncThumbnail(
          entryId: 'e1',
          attachmentId: 'a1',
          bytes: Uint8List(SyncOptions.defaultMaxThumbnailBytes + 1),
          mimeType: 'image/jpeg',
          updatedAtMs: 2000,
        );
        await expectLater(
          () => remote.uploadThumbnail(tooBig),
          throwsA(
            isA<SyncRemoteException>().having(
              (SyncRemoteException e) => e.kind,
              'kind',
              SyncErrorKind.invalidData,
            ),
          ),
        );
        expect(server.requests.length, requestsBefore);

        // Valid thumbnail round-trips cleanly.
        final Uint8List payload = Uint8List.fromList(<int>[1, 2, 3, 4, 5, 6]);
        final SyncThumbnail valid = SyncThumbnail(
          entryId: 'e1',
          attachmentId: 'a1',
          bytes: payload,
          mimeType: 'image/jpeg',
          updatedAtMs: 2000,
        );
        await remote.uploadThumbnail(valid);
        final SyncThumbnail? fetched = await remote.downloadThumbnail(
          entryId: 'e1',
          attachmentId: 'a1',
        );
        expect(fetched, isNotNull);
        expect(fetched!.bytes, payload);
        expect(fetched.mimeType, 'image/jpeg');
      },
    );

    test('maps transport exceptions and HTTP error statuses cleanly', () async {
      Future<SyncRemoteException> captureError(
        FutureOr<FirestoreHttpResponse> Function(_RecordedRequest) handler,
      ) async {
        final FirestoreSyncRemote remote = FirestoreSyncRemote(
          projectId: 'star-note-test',
          authProvider: _StaticTokenProvider(),
          transport: _ScriptedTransport(handler),
        );
        try {
          await remote.pull(limit: 10);
          fail('expected SyncRemoteException');
        } on SyncRemoteException catch (e) {
          return e;
        }
      }

      final SyncRemoteException offline = await captureError(
        (_) => throw const SocketException('no route'),
      );
      expect(offline.kind, SyncErrorKind.offline);

      final SyncRemoteException timeout = await captureError(
        (_) => throw TimeoutException('slow'),
      );
      expect(timeout.kind, SyncErrorKind.timeout);

      final SyncRemoteException rateLimited = await captureError(
        (_) => const FirestoreHttpResponse(
          statusCode: 429,
          headers: <String, String>{'retry-after': '45'},
          body: '{"error":{"status":"RESOURCE_EXHAUSTED"}}',
        ),
      );
      expect(rateLimited.kind, SyncErrorKind.rateLimited);
      expect(rateLimited.retryAfter, const Duration(seconds: 45));

      final SyncRemoteException forbidden = await captureError(
        (_) => const FirestoreHttpResponse(
          statusCode: 403,
          headers: <String, String>{},
          body: '{"error":{"status":"PERMISSION_DENIED"}}',
        ),
      );
      expect(forbidden.kind, SyncErrorKind.unauthorized);

      final SyncRemoteException serverErr = await captureError(
        (_) => const FirestoreHttpResponse(
          statusCode: 503,
          headers: <String, String>{},
          body: '{"error":{"status":"UNAVAILABLE"}}',
        ),
      );
      expect(serverErr.kind, SyncErrorKind.serverError);

      final SyncRemoteException failedPrecondition = await captureError(
        (_) => const FirestoreHttpResponse(
          statusCode: 400,
          headers: <String, String>{},
          body: '{"error":{"code":400,"status":"FAILED_PRECONDITION"}}',
        ),
      );
      expect(failedPrecondition.kind, SyncErrorKind.serverError);

      final SyncRemoteException invalidArg = await captureError(
        (_) => const FirestoreHttpResponse(
          statusCode: 400,
          headers: <String, String>{},
          body: '{"error":{"code":400,"status":"INVALID_ARGUMENT"}}',
        ),
      );
      expect(invalidArg.kind, SyncErrorKind.invalidData);
    });
  });

  group('End-to-end SyncEngine over FirestoreSyncRemote', () {
    test('two devices converge across inserts, LWW conflicts, tombstones, and thumbnails', () async {
      final _FakeClock clock = _FakeClock(DateTime.utc(2026, 12, 21, 14));
      final _FakeFirestoreServer server = _FakeFirestoreServer(
        initialServerTime: clock.current,
      );

      final UserDatabase dbA = UserDatabase.inMemory(clock: clock.call);
      final UserDatabase dbB = UserDatabase.inMemory(clock: clock.call);
      addTearDown(() async {
        await dbA.close();
        await dbB.close();
      });

      final _MemoryThumbnailStore thumbsA = _MemoryThumbnailStore();
      final _MemoryThumbnailStore thumbsB = _MemoryThumbnailStore();
      thumbsA.localFiles['C:/photos/m42.jpg'] = Uint8List.fromList(<int>[
        0xFF,
        0xD8,
        0xFF,
        0xE0,
        1,
        2,
        3,
      ]);

      final FirestoreSyncRemote remoteA = FirestoreSyncRemote(
        projectId: 'star-note-e2e',
        authProvider: _StaticTokenProvider(uid: 'uid-e2e'),
        transport: server,
      );
      final FirestoreSyncRemote remoteB = FirestoreSyncRemote(
        projectId: 'star-note-e2e',
        authProvider: _StaticTokenProvider(uid: 'uid-e2e'),
        transport: server,
      );

      final SyncEngine engineA = SyncEngine(
        db: dbA,
        remote: remoteA,
        deviceId: 'dev-a',
        clock: clock.call,
        thumbnailStore: thumbsA,
        options: const SyncOptions(
          syncPhotoThumbnails: true,
          pullPageSize: 2,
          pushBatchSize: 2,
        ),
      );
      final SyncEngine engineB = SyncEngine(
        db: dbB,
        remote: remoteB,
        deviceId: 'dev-b',
        clock: clock.call,
        thumbnailStore: thumbsB,
        options: const SyncOptions(
          syncPhotoThumbnails: true,
          pullPageSize: 2,
          pushBatchSize: 2,
        ),
      );

      // Device A creates a site, equipment, and a journal entry with photo.
      final DatabaseSiteStore sitesA = DatabaseSiteStore(dbA);
      final DatabaseEquipmentStore eqA = DatabaseEquipmentStore(dbA);
      final DatabaseJournalStore journalA = DatabaseJournalStore(dbA);

      await sitesA.save(
        SiteBook(
          sites: <ObservingSite>[
            ObservingSite(
              id: 'site-hehuanshan',
              name: 'Hehuanshan',
              latitudeDeg: 24.142,
              longitudeDeg: 121.275,
              elevationM: 3275,
              timeZoneId: 'Asia/Taipei',
            ),
          ],
          selectedId: 'site-hehuanshan',
        ),
      );
      await eqA.save(
        EquipmentBook(
          profiles: <EquipmentProfile>[
            EquipmentProfile(
              id: 'eq-dob',
              name: '8" Dobsonian',
              opticsKind: OpticsKind.telescope,
              apertureMm: 203,
              focalLengthMm: 1200,
            ),
          ],
          selectedId: 'eq-dob',
        ),
      );
      await journalA.save(
        JournalEntry(
          id: 'j-m42',
          observedAtUtc: DateTime.utc(2026, 12, 21, 13, 30),
          target: JournalTarget(
            id: 'M42',
            designation: 'M42',
            englishName: 'Orion Nebula',
            category: TargetCategory.nebula,
            messierNumber: 42,
          ),
          site: JournalSiteSnapshot(
            siteId: 'site-hehuanshan',
            name: 'Hehuanshan',
            latitudeDeg: 24.142,
            longitudeDeg: 121.275,
            elevationM: 3275,
            timeZoneId: 'Asia/Taipei',
          ),
          equipment: JournalEquipmentSnapshot(
            equipmentId: 'eq-dob',
            name: '8" Dobsonian',
            opticsKind: OpticsKind.telescope,
            apertureMm: 203,
          ),
          moon: JournalMoonSnapshot(
            phaseAngleDeg: 40,
            illuminatedFraction: 0.12,
            isWaxing: true,
            isUp: false,
          ),
          notes: 'Trapezium crisp',
          attachments: <JournalAttachment>[
            JournalAttachment(
              id: 'att-1',
              localPath: 'C:/photos/m42.jpg',
              kind: JournalAttachmentKind.photo,
            ),
          ],
        ),
      );

      final SyncResult resA1 = await engineA.sync();
      expect(resA1.isSuccess, isTrue);
      expect(resA1.pushedCount, greaterThanOrEqualTo(3));
      expect(resA1.thumbnailsUploaded, 1);

      // Device B pulls everything across paginated runQuery + downloads thumbnail.
      final SyncResult resB1 = await engineB.sync();
      expect(resB1.isSuccess, isTrue);
      expect(resB1.pulledCount, greaterThanOrEqualTo(3));
      expect(resB1.thumbnailsDownloaded, 1);

      final DatabaseSiteStore sitesB = DatabaseSiteStore(dbB);
      final DatabaseJournalStore journalB = DatabaseJournalStore(dbB);
      final SiteBook loadedSitesB = await sitesB.load();
      expect(loadedSitesB.sites.single.name, 'Hehuanshan');
      final JournalEntry? loadedJournalB = await journalB.findById('j-m42');
      expect(loadedJournalB, isNotNull);
      expect(loadedJournalB!.notes, 'Trapezium crisp');
      expect(thumbsB.downloaded.containsKey('j-m42/att-1'), isTrue);

      // Concurrent offline edits: A edits at t+1m, B edits at t+2m (B wins).
      clock.advance(const Duration(minutes: 1));
      await sitesA.save(
        SiteBook(
          sites: <ObservingSite>[
            ObservingSite(
              id: 'site-hehuanshan',
              name: 'Hehuanshan A',
              latitudeDeg: 24.142,
              longitudeDeg: 121.275,
              elevationM: 3275,
              timeZoneId: 'Asia/Taipei',
            ),
          ],
          selectedId: 'site-hehuanshan',
        ),
      );
      clock.advance(const Duration(minutes: 1));
      await sitesB.save(
        SiteBook(
          sites: <ObservingSite>[
            ObservingSite(
              id: 'site-hehuanshan',
              name: 'Hehuanshan B Winner',
              latitudeDeg: 24.142,
              longitudeDeg: 121.275,
              elevationM: 3275,
              timeZoneId: 'Asia/Taipei',
            ),
          ],
          selectedId: 'site-hehuanshan',
        ),
      );

      // B pushes first, then A syncs and converges to B's winner.
      expect((await engineB.sync()).isSuccess, isTrue);
      final SyncResult resA2 = await engineA.sync();
      expect(resA2.isSuccess, isTrue);
      expect((await sitesA.load()).sites.single.name, 'Hehuanshan B Winner');

      // Soft-delete tombstone on A propagates to B.
      clock.advance(const Duration(minutes: 1));
      await journalA.delete('j-m42');
      expect((await engineA.sync()).isSuccess, isTrue);
      expect((await engineB.sync()).isSuccess, isTrue);
      expect(await journalB.findById('j-m42'), isNull);
    });
  });

  group('Firebase security rules and indexes manifest', () {
    test('firebase/firestore.rules enforces least-privilege invariants', () {
      final File rulesFile = File('firebase/firestore.rules');
      expect(rulesFile.existsSync(), isTrue);
      final String content = rulesFile.readAsStringSync();
      expect(content, contains("rules_version = '2';"));
      expect(
        content,
        contains('request.auth != null && request.auth.uid == uid'),
      );
      expect(content, contains('match /sync_records/{recordDocId}'));
      expect(content, contains('match /sync_thumbnails/{thumbDocId}'));
      expect(content, contains('allow delete: if false;'));
      expect(content, contains('65536'));
      expect(content, contains('request.time'));
      expect(content, contains('local'));
      expect(content, contains('match /{document=**}'));
    });

    test('firebase/firestore.indexes.json is valid and exempts large fields', () {
      final File indexesFile = File('firebase/firestore.indexes.json');
      expect(indexesFile.existsSync(), isTrue);
      final Object? decoded = jsonDecode(indexesFile.readAsStringSync());
      expect(decoded, isA<Map<String, Object?>>());
      final Map<String, Object?> map = decoded! as Map<String, Object?>;
      expect(map['indexes'], isA<List<Object?>>());
      final List<Object?> overrides = map['fieldOverrides']! as List<Object?>;
      expect(overrides.length, 2);
      final Set<String> paths = <String>{
        for (final Object? o in overrides)
          '${(o! as Map<String, Object?>)['collectionGroup']}.${(o as Map<String, Object?>)['fieldPath']}',
      };
      expect(paths, <String>{
        'sync_records.payloadJson',
        'sync_thumbnails.data',
      });
    });
  });
}
