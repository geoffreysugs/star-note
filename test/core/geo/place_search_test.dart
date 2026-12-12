import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/place_search.dart';

const String _hehuan = '''
[
  {"place_id": 1, "lat": "24.1422", "lon": "121.2729",
   "category": "natural", "type": "peak",
   "display_name": "合歡山主峰, 仁愛鄉, 南投縣, 臺灣"},
  {"place_id": 2, "lat": "24.137", "lon": "121.276",
   "category": "tourism", "type": "viewpoint",
   "display_name": "合歡山暗空公園, 仁愛鄉, 南投縣, 臺灣"}
]
''';

/// Fake network: records each request and answers from [replies] in turn.
class _FakeNet {
  _FakeNet(this.replies);

  final List<Object> replies;
  final List<Uri> uris = <Uri>[];
  final List<Map<String, String>> headers = <Map<String, String>>[];
  final List<DateTime> sentAt = <DateTime>[];
  DateTime now = DateTime.utc(2026, 12, 13, 12);
  final List<Duration> waits = <Duration>[];

  Future<HttpReply> get(Uri uri, Map<String, String> h) async {
    uris.add(uri);
    headers.add(h);
    sentAt.add(now);
    final Object r = replies.removeAt(0);
    if (r is Exception) {
      throw r;
    }
    return r as HttpReply;
  }

  Future<void> wait(Duration d) async {
    waits.add(d);
    now = now.add(d);
  }

  NominatimPlaceSearch client({int cacheSize = 50}) => NominatimPlaceSearch(
    get: get,
    clock: () => now,
    wait: wait,
    cacheSize: cacheSize,
  );
}

HttpReply _ok(String body) => (status: 200, body: body);

void main() {
  group('parse', () {
    test('reads jsonv2 results in order', () {
      final List<PlaceResult> r = NominatimPlaceSearch.parse(_hehuan);
      expect(r, hasLength(2));
      expect(r[0].displayName, '合歡山主峰, 仁愛鄉, 南投縣, 臺灣');
      expect(r[0].shortName, '合歡山主峰');
      expect(r[0].latitudeDeg, closeTo(24.1422, 1e-9));
      expect(r[0].longitudeDeg, closeTo(121.2729, 1e-9));
      expect(r[0].kind, 'natural/peak');
      expect(r[1].kind, 'tourism/viewpoint');
    });

    test('skips entries without usable coordinates or name', () {
      final List<PlaceResult> r = NominatimPlaceSearch.parse('''
[
  {"lat": "x", "lon": "121", "display_name": "bad lat"},
  {"lat": "95", "lon": "121", "display_name": "out of range"},
  {"lat": "10", "lon": "-181", "display_name": "out of range"},
  {"lat": "10", "lon": "20"},
  {"lat": "10", "lon": "20", "display_name": "  "},
  "not an object",
  {"lat": -33.8568, "lon": 151.2153, "class": "tourism",
   "type": "attraction", "display_name": "Sydney Opera House"}
]
''');
      expect(r, hasLength(1));
      expect(r.single.shortName, 'Sydney Opera House');
      expect(r.single.latitudeDeg, closeTo(-33.8568, 1e-9));
      expect(r.single.kind, 'tourism/attraction');
    });

    test('a body that is not a JSON list is an error', () {
      for (final String body in <String>['<html>', '{"error": "x"}', '']) {
        expect(
          () => NominatimPlaceSearch.parse(body),
          throwsA(
            isA<PlaceSearchException>().having(
              (PlaceSearchException e) => e.error,
              'error',
              PlaceSearchError.badResponse,
            ),
          ),
        );
      }
    });

    test('short name of a name without commas is the whole name', () {
      const PlaceResult r = PlaceResult(
        displayName: 'Mauna Kea',
        latitudeDeg: 19.82,
        longitudeDeg: -155.47,
      );
      expect(r.shortName, 'Mauna Kea');
    });
  });

  group('request', () {
    test('asks Nominatim with the policy headers and parameters', () async {
      final _FakeNet net = _FakeNet(<Object>[_ok(_hehuan)]);
      final List<PlaceResult> r = await net.client().search(
        '  合歡山   暗空  ',
        language: 'zh-TW',
      );
      expect(r, hasLength(2));
      final Uri uri = net.uris.single;
      expect(uri.scheme, 'https');
      expect(uri.host, 'nominatim.openstreetmap.org');
      expect(uri.path, '/search');
      expect(uri.queryParameters['q'], '合歡山 暗空');
      expect(uri.queryParameters['format'], 'jsonv2');
      expect(uri.queryParameters['accept-language'], 'zh-TW');
      expect(uri.queryParameters['limit'], '10');
      final String ua = net.headers.single[HttpHeaders.userAgentHeader]!;
      expect(ua, startsWith('StarNote/'));
      expect(ua, isNot(contains('Dart')));
      // Identifies the app only: no e-mail address or other personal data.
      expect(ua, isNot(contains('@')));
    });

    test('an empty query sends nothing', () async {
      final _FakeNet net = _FakeNet(<Object>[]);
      final NominatimPlaceSearch c = net.client();
      expect(await c.search('   '), isEmpty);
      expect(c.requestCount, 0);
    });

    test('repeating a search answers from the cache', () async {
      final _FakeNet net = _FakeNet(<Object>[_ok(_hehuan)]);
      final NominatimPlaceSearch c = net.client();
      await c.search('Hehuanshan');
      final List<PlaceResult> again = await c.search(' hehuanshan ');
      expect(again, hasLength(2));
      expect(c.requestCount, 1);
    });

    test('the cache is per language', () async {
      final _FakeNet net = _FakeNet(<Object>[_ok(_hehuan), _ok(_hehuan)]);
      final NominatimPlaceSearch c = net.client();
      await c.search('Hehuanshan');
      await c.search('Hehuanshan', language: 'zh-TW');
      expect(c.requestCount, 2);
    });

    test('the cache drops the least recently used search', () async {
      final _FakeNet net = _FakeNet(<Object>[
        _ok('[]'),
        _ok('[]'),
        _ok('[]'),
        _ok('[]'),
      ]);
      final NominatimPlaceSearch c = net.client(cacheSize: 2);
      await c.search('a');
      await c.search('b');
      await c.search('a'); // a is now the most recent
      await c.search('c'); // evicts b
      expect(c.requestCount, 3);
      await c.search('a');
      expect(c.requestCount, 3);
      await c.search('b');
      expect(c.requestCount, 4);
    });

    test('failures are not cached', () async {
      final _FakeNet net = _FakeNet(<Object>[
        const SocketException('offline'),
        _ok(_hehuan),
      ]);
      final NominatimPlaceSearch c = net.client();
      await expectLater(
        c.search('Hehuanshan'),
        throwsA(
          isA<PlaceSearchException>().having(
            (PlaceSearchException e) => e.error,
            'error',
            PlaceSearchError.network,
          ),
        ),
      );
      expect(await c.search('Hehuanshan'), hasLength(2));
      expect(c.requestCount, 2);
    });

    test('HTTP errors map to refused or bad response', () async {
      final _FakeNet net = _FakeNet(<Object>[
        (status: 429, body: ''),
        (status: 403, body: ''),
        (status: 500, body: ''),
        TimeoutException('slow'),
        const HandshakeException('certificate verify failed'),
        const HttpException('connection closed'),
        const FormatException('Missing extension byte'),
      ]);
      final NominatimPlaceSearch c = net.client();
      Future<PlaceSearchError> errorOf(String q) async {
        try {
          await c.search(q);
        } on PlaceSearchException catch (e) {
          return e.error;
        }
        fail('expected an error');
      }

      expect(await errorOf('a'), PlaceSearchError.refused);
      expect(await errorOf('b'), PlaceSearchError.refused);
      expect(await errorOf('c'), PlaceSearchError.badResponse);
      expect(await errorOf('d'), PlaceSearchError.network);
      // TLS failures are IOExceptions but not SocketExceptions.
      expect(await errorOf('e'), PlaceSearchError.network);
      expect(await errorOf('f'), PlaceSearchError.network);
      // A body that is not UTF-8 fails while decoding, before parse().
      expect(await errorOf('g'), PlaceSearchError.badResponse);
    });
  });

  group('rate limit', () {
    test('requests start at least one second apart', () async {
      final _FakeNet net = _FakeNet(<Object>[_ok('[]'), _ok('[]'), _ok('[]')]);
      final NominatimPlaceSearch c = net.client();
      await c.search('a');
      net.now = net.now.add(const Duration(milliseconds: 300));
      await c.search('b');
      await c.search('c');
      expect(net.sentAt, hasLength(3));
      for (int i = 1; i < net.sentAt.length; i++) {
        expect(
          net.sentAt[i].difference(net.sentAt[i - 1]),
          greaterThanOrEqualTo(NominatimPlaceSearch.minInterval),
        );
      }
      expect(net.waits.first, const Duration(milliseconds: 700));
    });

    test('searches sent together still go out one per second', () async {
      final _FakeNet net = _FakeNet(<Object>[_ok('[]'), _ok('[]'), _ok('[]')]);
      final NominatimPlaceSearch c = net.client();
      await Future.wait(<Future<List<PlaceResult>>>[
        c.search('a'),
        c.search('b'),
        c.search('c'),
      ]);
      expect(net.sentAt, hasLength(3));
      for (int i = 1; i < net.sentAt.length; i++) {
        expect(
          net.sentAt[i].difference(net.sentAt[i - 1]),
          greaterThanOrEqualTo(NominatimPlaceSearch.minInterval),
        );
      }
    });

    test('no wait after more than a second has passed', () async {
      final _FakeNet net = _FakeNet(<Object>[_ok('[]'), _ok('[]')]);
      final NominatimPlaceSearch c = net.client();
      await c.search('a');
      net.now = net.now.add(const Duration(seconds: 5));
      await c.search('b');
      expect(net.waits, isEmpty);
    });

    test('the same search in flight twice is sent once', () async {
      final _FakeNet net = _FakeNet(<Object>[_ok(_hehuan)]);
      final NominatimPlaceSearch c = net.client();
      final List<List<PlaceResult>> r = await Future.wait(
        <Future<List<PlaceResult>>>[c.search('Hehuan'), c.search('hehuan')],
      );
      expect(r[0], hasLength(2));
      expect(r[1], hasLength(2));
      expect(c.requestCount, 1);
    });
  });
}
