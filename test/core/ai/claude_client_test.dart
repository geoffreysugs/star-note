import 'dart:async';
import 'dart:convert' show jsonDecode, jsonEncode, utf8;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/ai/ai.dart';
import 'package:star_note/core/secure/secure.dart';

class _CapturedRequest {
  _CapturedRequest({
    required this.uri,
    required this.headers,
    required this.body,
    required this.isStream,
  });

  final Uri uri;
  final Map<String, String> headers;
  final String body;
  final bool isStream;
}

class _FakeClaudeTransport implements ClaudeHttpTransport {
  final List<_CapturedRequest> captured = <_CapturedRequest>[];

  Future<ClaudeHttpResponse> Function(_CapturedRequest req)? onPost;
  Future<ClaudeHttpStreamResponse> Function(_CapturedRequest req)? onPostStream;

  @override
  Future<ClaudeHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
    required int maxResponseBytes,
  }) async {
    final _CapturedRequest req = _CapturedRequest(
      uri: uri,
      headers: Map<String, String>.from(headers),
      body: body,
      isStream: false,
    );
    captured.add(req);
    return onPost!(req);
  }

  @override
  Future<ClaudeHttpStreamResponse> postStream({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
    required Duration connectTimeout,
    required Duration requestTimeout,
  }) async {
    final _CapturedRequest req = _CapturedRequest(
      uri: uri,
      headers: Map<String, String>.from(headers),
      body: body,
      isStream: true,
    );
    captured.add(req);
    return onPostStream!(req);
  }
}

class _CorruptedSecureStorage implements SecureStorage {
  @override
  bool get isSupported => true;

  @override
  Future<bool> containsKey(String key) async => true;

  @override
  Future<void> delete(String key) async {}

  @override
  Future<void> deleteAll(Iterable<String> keys) async {}

  @override
  Future<String?> read(String key) async {
    throw const SecureStorageException(
      SecureStorageError.corrupted,
      'Stored credential could not be decrypted.',
    );
  }

  @override
  Future<void> write(String key, String value) async {}
}

void main() {
  const String sampleKey = 'sk-ant-api03-test-secret-key-9876543210';

  group('ClaudeClient key management & security', () {
    test('saves, reads presence, and deletes key via SecureStorage', () async {
      final MemorySecureStorage storage = MemorySecureStorage();
      final ClaudeClient client = ClaudeClient(
        secureStorage: storage,
        transport: _FakeClaudeTransport(),
      );

      expect(await client.hasApiKey(), isFalse);
      await client.saveApiKey('  $sampleKey\n');
      expect(await client.hasApiKey(), isTrue);
      expect(
        await storage.read(SecureStorageKeys.claudeApiKey),
        equals(sampleKey),
      );

      await client.deleteApiKey();
      expect(await client.hasApiKey(), isFalse);
    });

    test('rejects empty, whitespace-containing, and oversized keys', () async {
      final ClaudeClient client = ClaudeClient(
        secureStorage: MemorySecureStorage(),
        transport: _FakeClaudeTransport(),
      );

      await expectLater(
        client.saveApiKey('   '),
        throwsA(
          isA<ClaudeException>().having(
            (ClaudeException e) => e.kind,
            'kind',
            ClaudeErrorKind.missingApiKey,
          ),
        ),
      );

      await expectLater(
        client.saveApiKey('sk-ant-bad\r\nX-Injected: true'),
        throwsA(
          isA<ClaudeException>().having(
            (ClaudeException e) => e.kind,
            'kind',
            ClaudeErrorKind.invalidApiKey,
          ),
        ),
      );

      await expectLater(
        client.saveApiKey('sk-ant-bad key with space'),
        throwsA(
          isA<ClaudeException>().having(
            (ClaudeException e) => e.kind,
            'kind',
            ClaudeErrorKind.invalidApiKey,
          ),
        ),
      );

      final String oversized =
          'a' * (SecureStorageLimits.maxValueUtf8Bytes + 1);
      await expectLater(
        client.saveApiKey(oversized),
        throwsA(
          isA<ClaudeException>().having(
            (ClaudeException e) => e.kind,
            'kind',
            ClaudeErrorKind.invalidApiKey,
          ),
        ),
      );
    });

    test(
      'reports unsupported SecureStorage cleanly without plaintext fallback',
      () async {
        final ClaudeClient client = ClaudeClient(
          secureStorage: const UnsupportedSecureStorage(),
          transport: _FakeClaudeTransport(),
        );
        expect(client.isSecureStorageSupported, isFalse);
        expect(await client.hasApiKey(), isFalse);
        await expectLater(
          client.saveApiKey(sampleKey),
          throwsA(
            isA<SecureStorageException>().having(
              (SecureStorageException e) => e.error,
              'error',
              SecureStorageError.unsupported,
            ),
          ),
        );
      },
    );

    test('DartIoClaudeTransport rejects non-HTTPS or credentialed URIs', () {
      expect(
        () => DartIoClaudeTransport.assertSecureHttpsUri(
          Uri.parse('http://api.anthropic.com/v1/messages'),
        ),
        throwsA(isA<HttpException>()),
      );
      expect(
        () => DartIoClaudeTransport.assertSecureHttpsUri(
          Uri.parse('https://user:pass@api.anthropic.com/v1/messages'),
        ),
        throwsA(isA<HttpException>()),
      );
      expect(
        () => DartIoClaudeTransport.assertSecureHttpsUri(
          ClaudeClient.defaultEndpoint,
        ),
        returnsNormally,
      );
    });

    test('never leaks API key in exception message or toString', () async {
      final MemorySecureStorage storage = MemorySecureStorage();
      await storage.write(SecureStorageKeys.claudeApiKey, sampleKey);
      final _FakeClaudeTransport transport = _FakeClaudeTransport()
        ..onPost = (_) async => ClaudeHttpResponse(
          statusCode: 401,
          headers: const <String, String>{},
          body: jsonEncode(<String, Object?>{
            'type': 'error',
            'error': <String, Object?>{
              'type': 'authentication_error',
              'message': 'Invalid x-api-key: $sampleKey',
            },
          }),
        );
      final ClaudeClient client = ClaudeClient(
        secureStorage: storage,
        transport: transport,
      );

      try {
        await client.sendMessage(
          ClaudeRequest(
            messages: const <ClaudeMessage>[ClaudeMessage.user('Hello')],
          ),
        );
        fail('Expected ClaudeException');
      } on ClaudeException catch (e) {
        expect(e.kind, ClaudeErrorKind.invalidApiKey);
        expect(e.message, isNot(contains(sampleKey)));
        expect(e.toString(), isNot(contains(sampleKey)));
        expect(e.message, contains('[REDACTED]'));
      }
    });
  });

  group('ClaudeClient.sendMessage (non-streaming)', () {
    test('sends required headers and parses response and usage', () async {
      final MemorySecureStorage storage = MemorySecureStorage();
      await storage.write(SecureStorageKeys.claudeApiKey, sampleKey);
      final _FakeClaudeTransport transport = _FakeClaudeTransport()
        ..onPost = (_CapturedRequest req) async {
          expect(req.uri, ClaudeClient.defaultEndpoint);
          expect(req.headers['x-api-key'], sampleKey);
          expect(
            req.headers['anthropic-version'],
            ClaudeClient.anthropicVersion,
          );
          expect(req.headers['content-type'], 'application/json');
          expect(req.headers['accept'], 'application/json');
          expect(req.headers['user-agent'], contains('StarNote/'));

          final Map<String, Object?> body =
              jsonDecode(req.body) as Map<String, Object?>;
          expect(body['model'], ClaudeModels.defaultModel);
          expect(body['system'], 'System grounding');
          expect(body['max_tokens'], 256);
          expect(body.containsKey('stream'), isFalse);

          return ClaudeHttpResponse(
            statusCode: 200,
            headers: const <String, String>{'content-type': 'application/json'},
            body: jsonEncode(<String, Object?>{
              'id': 'msg_01ABC',
              'type': 'message',
              'model': ClaudeModels.defaultModel,
              'stop_reason': 'end_turn',
              'content': <Map<String, Object?>>[
                <String, Object?>{'type': 'text', 'text': 'M42 transits at '},
                <String, Object?>{'type': 'text', 'text': '22:40.'},
              ],
              'usage': <String, Object?>{
                'input_tokens': 120,
                'output_tokens': 18,
              },
            }),
          );
        };

      final ClaudeClient client = ClaudeClient(
        secureStorage: storage,
        transport: transport,
      );
      final ClaudeResponse response = await client.sendMessage(
        ClaudeRequest(
          system: 'System grounding',
          maxTokens: 256,
          messages: const <ClaudeMessage>[
            ClaudeMessage.user('When is M42 highest?'),
          ],
        ),
      );

      expect(response.id, 'msg_01ABC');
      expect(response.model, ClaudeModels.defaultModel);
      expect(response.text, 'M42 transits at 22:40.');
      expect(response.stopReason, 'end_turn');
      expect(response.usage.inputTokens, 120);
      expect(response.usage.outputTokens, 18);
      expect(response.usage.totalTokens, 138);
    });

    test('classifies HTTP and transport errors accurately', () async {
      final MemorySecureStorage storage = MemorySecureStorage();
      await storage.write(SecureStorageKeys.claudeApiKey, sampleKey);

      Future<ClaudeException> expectError(
        Future<ClaudeHttpResponse> Function(_CapturedRequest) handler,
      ) async {
        final _FakeClaudeTransport transport = _FakeClaudeTransport()
          ..onPost = handler;
        final ClaudeClient client = ClaudeClient(
          secureStorage: storage,
          transport: transport,
        );
        try {
          await client.sendMessage(
            ClaudeRequest(
              messages: const <ClaudeMessage>[ClaudeMessage.user('Hi')],
            ),
          );
          fail('Expected ClaudeException');
        } on ClaudeException catch (e) {
          return e;
        }
      }

      // 401 -> invalidApiKey
      final ClaudeException e401 = await expectError(
        (_) async => const ClaudeHttpResponse(
          statusCode: 401,
          headers: <String, String>{},
          body: '{"error":{"type":"authentication_error","message":"bad key"}}',
        ),
      );
      expect(e401.kind, ClaudeErrorKind.invalidApiKey);
      expect(e401.statusCode, 401);

      // 400 billing / credit exhausted -> quotaExceeded
      final ClaudeException eQuota = await expectError(
        (_) async => const ClaudeHttpResponse(
          statusCode: 400,
          headers: <String, String>{},
          body: '{"error":{"type":"invalid_request_error","message":"Your credit balance is too low to access the Anthropic API."}}',
        ),
      );
      expect(eQuota.kind, ClaudeErrorKind.quotaExceeded);

      // 429 rate limited with Retry-After -> rateLimited
      final ClaudeException e429 = await expectError(
        (_) async => const ClaudeHttpResponse(
          statusCode: 429,
          headers: <String, String>{'retry-after': '12'},
          body: '{"error":{"type":"rate_limit_error","message":"slow down"}}',
        ),
      );
      expect(e429.kind, ClaudeErrorKind.rateLimited);
      expect(e429.retryAfter, const Duration(seconds: 12));

      // 529 overloaded -> overloaded
      final ClaudeException e529 = await expectError(
        (_) async => const ClaudeHttpResponse(
          statusCode: 529,
          headers: <String, String>{},
          body: '{"error":{"type":"overloaded_error","message":"busy"}}',
        ),
      );
      expect(e529.kind, ClaudeErrorKind.overloaded);

      // 302 redirect rejected -> protocolError
      final ClaudeException e302 = await expectError(
        (_) async => const ClaudeHttpResponse(
          statusCode: 302,
          headers: <String, String>{'location': 'https://evil.example/'},
          body: '',
        ),
      );
      expect(e302.kind, ClaudeErrorKind.protocolError);

      // 404 model not found -> modelUnavailable
      final ClaudeException e404 = await expectError(
        (_) async => const ClaudeHttpResponse(
          statusCode: 404,
          headers: <String, String>{},
          body: '{"error":{"type":"not_found_error","message":"model not found"}}',
        ),
      );
      expect(e404.kind, ClaudeErrorKind.modelUnavailable);
      expect(e404.statusCode, 404);

      // 500 server error -> serverError
      final ClaudeException e500 = await expectError(
        (_) async => const ClaudeHttpResponse(
          statusCode: 500,
          headers: <String, String>{},
          body: '{"error":{"type":"api_error","message":"internal"}}',
        ),
      );
      expect(e500.kind, ClaudeErrorKind.serverError);

      // SocketException -> offline
      final ClaudeException eOffline = await expectError(
        (_) async => throw const SocketException('No route to host'),
      );
      expect(eOffline.kind, ClaudeErrorKind.offline);

      // TimeoutException -> timeout
      final ClaudeException eTimeout = await expectError(
        (_) async => throw TimeoutException('Request timed out'),
      );
      expect(eTimeout.kind, ClaudeErrorKind.timeout);

      // Malformed JSON -> protocolError
      final ClaudeException eJson = await expectError(
        (_) async => const ClaudeHttpResponse(
          statusCode: 200,
          headers: <String, String>{},
          body: 'not json',
        ),
      );
      expect(eJson.kind, ClaudeErrorKind.protocolError);
    });
  });

  group('ClaudeClient.streamMessage (SSE)', () {
    test(
      'parses multi-chunk UTF-8 SSE events and closes transport cleanly',
      () async {
        final MemorySecureStorage storage = MemorySecureStorage();
        await storage.write(SecureStorageKeys.claudeApiKey, sampleKey);
        bool closed = false;

        final String ssePayload = <String>[
          'event: message_start',
          'data: {"type":"message_start","message":{"id":"msg_stream_1","model":"claude-sonnet-5-5","usage":{"input_tokens":50}}}',
          '',
          'event: ping',
          'data: {"type":"ping"}',
          '',
          'event: content_block_delta',
          'data: {"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"今晚 22:40 "}}',
          '',
          'event: content_block_delta',
          'data: {"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"看 M42。"}}',
          '',
          'event: message_delta',
          'data: {"type":"message_delta","delta":{"stop_reason":"end_turn"},"usage":{"output_tokens":14}}',
          '',
          'event: message_stop',
          'data: {"type":"message_stop"}',
          '',
        ].join('\r\n');

        // Split into tiny 7-byte chunks to force multi-byte UTF-8 boundaries.
        final List<int> allBytes = utf8.encode(ssePayload);
        final List<List<int>> chunks = <List<int>>[];
        for (int i = 0; i < allBytes.length; i += 7) {
          chunks.add(
            allBytes.sublist(
              i,
              i + 7 > allBytes.length ? allBytes.length : i + 7,
            ),
          );
        }

        final _FakeClaudeTransport transport = _FakeClaudeTransport()
          ..onPostStream = (_CapturedRequest req) async {
            expect(req.headers['accept'], 'text/event-stream');
            final Map<String, Object?> body =
                jsonDecode(req.body) as Map<String, Object?>;
            expect(body['stream'], isTrue);
            return ClaudeHttpStreamResponse(
              statusCode: 200,
              headers: const <String, String>{
                'content-type': 'text/event-stream',
              },
              byteStream: Stream<List<int>>.fromIterable(chunks),
              onClose: () async {
                closed = true;
              },
            );
          };

        final ClaudeClient client = ClaudeClient(
          secureStorage: storage,
          transport: transport,
        );
        final List<ClaudeStreamEvent> events = await client
            .streamMessage(
              ClaudeRequest(
                messages: const <ClaudeMessage>[ClaudeMessage.user('今晚看什麼？')],
              ),
            )
            .toList();

        expect(closed, isTrue);
        expect(events.whereType<ClaudeMessageStartEvent>().length, 1);
        final List<String> deltas = events
            .whereType<ClaudeTextDeltaEvent>()
            .map((ClaudeTextDeltaEvent e) => e.text)
            .toList();
        expect(deltas, <String>['今晚 22:40 ', '看 M42。']);
        final ClaudeMessageDoneEvent done = events
            .whereType<ClaudeMessageDoneEvent>()
            .single;
        expect(done.id, 'msg_stream_1');
        expect(done.fullText, '今晚 22:40 看 M42。');
        expect(done.stopReason, 'end_turn');
        expect(done.usage.inputTokens, 50);
        expect(done.usage.outputTokens, 14);
      },
    );

    test('surfaces inline SSE error events as typed ClaudeException', () async {
      final MemorySecureStorage storage = MemorySecureStorage();
      await storage.write(SecureStorageKeys.claudeApiKey, sampleKey);
      bool closed = false;

      const String sseError =
          'event: error\n'
          'data: {"type":"error","error":{"type":"overloaded_error","message":"Overloaded"}}\n\n';

      final _FakeClaudeTransport transport = _FakeClaudeTransport()
        ..onPostStream = (_) async => ClaudeHttpStreamResponse(
          statusCode: 200,
          headers: const <String, String>{'content-type': 'text/event-stream'},
          byteStream: Stream<List<int>>.value(utf8.encode(sseError)),
          onClose: () async {
            closed = true;
          },
        );

      final ClaudeClient client = ClaudeClient(
        secureStorage: storage,
        transport: transport,
      );

      await expectLater(
        client
            .streamMessage(
              ClaudeRequest(
                messages: const <ClaudeMessage>[ClaudeMessage.user('Hi')],
              ),
            )
            .toList(),
        throwsA(
          isA<ClaudeException>().having(
            (ClaudeException e) => e.kind,
            'kind',
            ClaudeErrorKind.overloaded,
          ),
        ),
      );
      expect(closed, isTrue);
    });

    test('classifies non-200 streaming response status codes', () async {
      final MemorySecureStorage storage = MemorySecureStorage();
      await storage.write(SecureStorageKeys.claudeApiKey, sampleKey);
      final _FakeClaudeTransport transport = _FakeClaudeTransport()
        ..onPostStream = (_) async => ClaudeHttpStreamResponse(
          statusCode: 401,
          headers: const <String, String>{},
          byteStream: Stream<List<int>>.value(
            utf8.encode(
              '{"error":{"type":"authentication_error","message":"invalid"}}',
            ),
          ),
        );

      final ClaudeClient client = ClaudeClient(
        secureStorage: storage,
        transport: transport,
      );
      await expectLater(
        client
            .streamMessage(
              ClaudeRequest(
                messages: const <ClaudeMessage>[ClaudeMessage.user('Hi')],
              ),
            )
            .toList(),
        throwsA(
          isA<ClaudeException>().having(
            (ClaudeException e) => e.kind,
            'kind',
            ClaudeErrorKind.invalidApiKey,
          ),
        ),
      );
    });

    test('throws protocolError when stream ends before message_stop', () async {
      final MemorySecureStorage storage = MemorySecureStorage();
      await storage.write(SecureStorageKeys.claudeApiKey, sampleKey);
      bool closed = false;

      final String truncatedSse = <String>[
        'event: message_start',
        'data: {"type":"message_start","message":{"id":"msg_trunc","model":"claude-sonnet-5-5","usage":{"input_tokens":10}}}',
        '',
        'event: content_block_delta',
        'data: {"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"第一段"}}',
        '',
        'event: content_block_delta',
        'data: {"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"第二段"}}',
        '',
      ].join('\n');

      final _FakeClaudeTransport transport = _FakeClaudeTransport()
        ..onPostStream = (_) async => ClaudeHttpStreamResponse(
          statusCode: 200,
          headers: const <String, String>{'content-type': 'text/event-stream'},
          byteStream: Stream<List<int>>.value(utf8.encode(truncatedSse)),
          onClose: () async {
            closed = true;
          },
        );

      final ClaudeClient client = ClaudeClient(
        secureStorage: storage,
        transport: transport,
      );
      final List<ClaudeStreamEvent> received = <ClaudeStreamEvent>[];
      ClaudeException? caught;
      try {
        await for (final ClaudeStreamEvent event in client.streamMessage(
          ClaudeRequest(
            messages: const <ClaudeMessage>[ClaudeMessage.user('Hi')],
          ),
        )) {
          received.add(event);
        }
      } on ClaudeException catch (e) {
        caught = e;
      }

      expect(closed, isTrue);
      expect(
        received.whereType<ClaudeTextDeltaEvent>().map((e) => e.text),
        <String>['第一段', '第二段'],
      );
      expect(caught, isNotNull);
      expect(caught!.kind, ClaudeErrorKind.protocolError);
    });

    test('flushes trailing message_stop without final blank line', () async {
      final MemorySecureStorage storage = MemorySecureStorage();
      await storage.write(SecureStorageKeys.claudeApiKey, sampleKey);

      final String noTrailingBlankLineSse = <String>[
        'event: message_start',
        'data: {"type":"message_start","message":{"id":"msg_flush","model":"claude-sonnet-5-5","usage":{"input_tokens":5}}}',
        '',
        'event: content_block_delta',
        'data: {"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"OK"}}',
        '',
        'event: message_stop',
        'data: {"type":"message_stop"}',
      ].join('\n');

      final _FakeClaudeTransport transport = _FakeClaudeTransport()
        ..onPostStream = (_) async => ClaudeHttpStreamResponse(
          statusCode: 200,
          headers: const <String, String>{'content-type': 'text/event-stream'},
          byteStream: Stream<List<int>>.value(
            utf8.encode(noTrailingBlankLineSse),
          ),
        );

      final ClaudeClient client = ClaudeClient(
        secureStorage: storage,
        transport: transport,
      );
      final List<ClaudeStreamEvent> events = await client
          .streamMessage(
            ClaudeRequest(
              messages: const <ClaudeMessage>[ClaudeMessage.user('Hi')],
            ),
          )
          .toList();

      final ClaudeMessageDoneEvent done = events
          .whereType<ClaudeMessageDoneEvent>()
          .single;
      expect(done.id, 'msg_flush');
      expect(done.fullText, 'OK');
    });

    test('wraps SecureStorageException from read into ClaudeException(missingApiKey)', () async {
      final _CorruptedSecureStorage storage = _CorruptedSecureStorage();
      final ClaudeClient client = ClaudeClient(
        secureStorage: storage,
        transport: _FakeClaudeTransport(),
      );

      await expectLater(
        client.sendMessage(
          ClaudeRequest(
            messages: const <ClaudeMessage>[ClaudeMessage.user('Hi')],
          ),
        ),
        throwsA(
          isA<ClaudeException>().having(
            (ClaudeException e) => e.kind,
            'kind',
            ClaudeErrorKind.missingApiKey,
          ),
        ),
      );

      await expectLater(
        client
            .streamMessage(
              ClaudeRequest(
                messages: const <ClaudeMessage>[ClaudeMessage.user('Hi')],
              ),
            )
            .toList(),
        throwsA(
          isA<ClaudeException>().having(
            (ClaudeException e) => e.kind,
            'kind',
            ClaudeErrorKind.missingApiKey,
          ),
        ),
      );
    });
  });

  group('ClaudeClient.testConnection', () {
    test(
      'returns ok with model name on 200 and typed failure otherwise',
      () async {
        final MemorySecureStorage storage = MemorySecureStorage();
        final _FakeClaudeTransport transport = _FakeClaudeTransport()
          ..onPost = (_) async => ClaudeHttpResponse(
            statusCode: 200,
            headers: const <String, String>{},
            body: jsonEncode(<String, Object?>{
              'id': 'msg_ping',
              'model': ClaudeModels.fastModel,
              'content': <Map<String, Object?>>[
                <String, Object?>{'type': 'text', 'text': 'OK'},
              ],
            }),
          );

        final ClaudeClient client = ClaudeClient(
          secureStorage: storage,
          transport: transport,
        );

        // Missing key returns failure without throwing.
        final ClaudeConnectionTestResult missing = await client
            .testConnection();
        expect(missing.isOk, isFalse);
        expect(missing.errorKind, ClaudeErrorKind.missingApiKey);

        // Valid override succeeds.
        final ClaudeConnectionTestResult ok = await client.testConnection(
          apiKeyOverride: sampleKey,
        );
        expect(ok.isOk, isTrue);
        expect(ok.model, ClaudeModels.fastModel);
      },
    );
  });
}
