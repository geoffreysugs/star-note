import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/observing_site.dart';

ObservingSite _site(
  String id, {
  String name = 'Hehuan',
  double lat = 24.137,
  double lon = 121.27,
  double elev = 3275,
  String zone = 'Asia/Taipei',
  bool manual = false,
}) => ObservingSite(
  id: id,
  name: name,
  latitudeDeg: lat,
  longitudeDeg: lon,
  elevationM: elev,
  timeZoneId: zone,
  timeZoneManual: manual,
);

void main() {
  group('ObservingSite.validate', () {
    SiteProblem? check({
      String name = 'x',
      double lat = 0,
      double lon = 0,
      double elev = 0,
      String zone = 'Etc/GMT',
    }) => ObservingSite.validate(
      name: name,
      latitudeDeg: lat,
      longitudeDeg: lon,
      elevationM: elev,
      timeZoneId: zone,
    );

    test('accepts the edges of each range', () {
      expect(check(lat: 90, lon: 180, elev: 9000), isNull);
      expect(check(lat: -90, lon: -180, elev: -500), isNull);
      expect(check(name: 'a' * ObservingSite.maxNameLength), isNull);
    });

    test('names the first problem', () {
      expect(check(name: '  '), SiteProblem.nameEmpty);
      expect(
        check(name: 'a' * (ObservingSite.maxNameLength + 1)),
        SiteProblem.nameTooLong,
      );
      expect(check(lat: 90.1), SiteProblem.latitude);
      expect(check(lat: double.nan), SiteProblem.latitude);
      expect(check(lon: -180.1), SiteProblem.longitude);
      expect(check(elev: 9001), SiteProblem.elevation);
      expect(check(elev: double.infinity), SiteProblem.elevation);
      expect(check(zone: 'Mars/Olympus'), SiteProblem.timeZone);
    });

    test('the constructor refuses invalid values', () {
      expect(() => _site(''), throwsArgumentError);
      expect(() => _site('a', lat: 91), throwsArgumentError);
      expect(() => _site('a', zone: 'Nowhere'), throwsArgumentError);
    });
  });

  test('JSON round trip keeps every field', () {
    final ObservingSite s = _site(
      'a',
      name: '自家頂樓',
      lat: -33.868,
      lon: 151.209,
      elev: -12.5,
      zone: 'Australia/Sydney',
      manual: true,
    );
    final ObservingSite back = ObservingSite.fromJson(
      jsonDecode(jsonEncode(s.toJson())),
    );
    expect(back, s);
    expect(back.hashCode, s.hashCode);
  });

  test('fromJson rejects missing, mistyped and invalid fields', () {
    final Map<String, Object?> good = _site('a').toJson();
    expect(ObservingSite.fromJson(good), _site('a'));
    for (final String key in good.keys) {
      expect(
        () => ObservingSite.fromJson(<String, Object?>{...good}..remove(key)),
        throwsFormatException,
        reason: 'missing $key',
      );
    }
    expect(
      () => ObservingSite.fromJson(<String, Object?>{...good, 'lat': '24'}),
      throwsFormatException,
    );
    expect(
      () => ObservingSite.fromJson(<String, Object?>{...good, 'lat': 100}),
      throwsFormatException,
    );
    expect(
      () => ObservingSite.fromJson(<String, Object?>{...good, 'id': ''}),
      throwsFormatException,
    );
    expect(() => ObservingSite.fromJson(<Object>[]), throwsFormatException);
    // Integers are fine for numeric fields.
    expect(
      ObservingSite.fromJson(<String, Object?>{...good, 'elevationM': 3275})
          .elevationM,
      3275,
    );
  });

  test('an unknown saved zone is replaced, not fatal', () {
    final Map<String, Object?> json = <String, Object?>{
      ..._site('a').toJson(),
      'lon': 121.5,
      'timeZone': 'Mars/Olympus',
      'timeZoneManual': true,
    };
    final List<String> told = <String>[];
    final ObservingSite s = ObservingSite.fromJson(
      json,
      onZoneReplaced: (ObservingSite site, String zone) =>
          told.add('${site.id} $zone'),
    );
    // 121.5° E → UTC+8, which the tz database names Etc/GMT-8.
    expect(s.timeZoneId, 'Etc/GMT-8');
    // It follows the coordinates again so the editor can look it up.
    expect(s.timeZoneManual, isFalse);
    expect(s.unknownTimeZoneId, 'Mars/Olympus');
    expect(told, <String>['a Mars/Olympus']);

    // Serialising and parsing again preserves the unverified unknown zone id
    // so the replacement notice is not lost when another site is saved.
    final List<String> toldReload = <String>[];
    final ObservingSite reloaded = ObservingSite.fromJson(
      jsonDecode(jsonEncode(s.toJson())),
      onZoneReplaced: (ObservingSite site, String zone) =>
          toldReload.add('${site.id} $zone'),
    );
    expect(reloaded, s);
    expect(reloaded.unknownTimeZoneId, 'Mars/Olympus');
    expect(toldReload, <String>['a Mars/Olympus']);

    // Clearing unknownTimeZoneId omits it from JSON.
    final ObservingSite confirmed = s.copyWith(unknownTimeZoneId: null);
    expect(confirmed.unknownTimeZoneId, isNull);
    expect(confirmed.toJson().containsKey('unknownTimeZone'), isFalse);

    // If a future tz database release restores the stored id, it recovers
    // automatically and clears the unverified flag.
    final ObservingSite recovered = ObservingSite.fromJson(<String, Object?>{
      ...s.toJson(),
      'unknownTimeZone': 'Asia/Taipei',
    });
    expect(recovered.timeZoneId, 'Asia/Taipei');
    expect(recovered.unknownTimeZoneId, isNull);

    // Mistyped unknownTimeZone is rejected.
    expect(
      () => ObservingSite.fromJson(<String, Object?>{
        ...s.toJson(),
        'unknownTimeZone': 42,
      }),
      throwsFormatException,
    );

    // The rest of the book survives.
    final String book =
        '{"formatVersion": 1, "selected": "a", "sites": ['
        '${jsonEncode(json)}, ${jsonEncode(_site('b').toJson())}]}';
    final SiteBook parsed = SiteBook.parse(book);
    expect(parsed.sites.map((ObservingSite x) => x.id), <String>['a', 'b']);
    expect(parsed.byId('b'), _site('b'));
  });

  group('SiteBook', () {
    test('empty book has no selection', () {
      final SiteBook b = SiteBook();
      expect(b.sites, isEmpty);
      expect(b.selected, isNull);
    });

    test('first site is used until another is chosen', () {
      SiteBook b = SiteBook().put(_site('a'));
      expect(b.selected?.id, 'a');
      b = b.put(_site('b', name: 'Kenting'));
      expect(b.selected?.id, 'a');
      b = b.put(_site('c', name: 'Alishan'), select: true);
      expect(b.selected?.id, 'c');
      expect(
        <String>[for (final ObservingSite s in b.sites) s.id],
        <String>['a', 'b', 'c'],
      );
    });

    test('put replaces in place', () {
      final SiteBook b = SiteBook()
          .put(_site('a'))
          .put(_site('b'))
          .put(_site('a', name: 'Wuling'));
      expect(b.sites.map((ObservingSite s) => s.name), <String>[
        'Wuling',
        'Hehuan',
      ]);
    });

    test('removing the site in use falls back to the first', () {
      SiteBook b = SiteBook()
          .put(_site('a'))
          .put(_site('b'))
          .put(_site('c'))
          .select('b');
      b = b.remove('b');
      expect(b.selected?.id, 'a');
      b = b.remove('c');
      expect(b.selected?.id, 'a');
      b = b.remove('a');
      expect(b.selected, isNull);
      expect(b.selectedId, isNull);
    });

    test('select needs an existing id; duplicates are refused', () {
      expect(() => SiteBook().select('x'), throwsArgumentError);
      expect(
        () => SiteBook(sites: <ObservingSite>[_site('a'), _site('a')]),
        throwsArgumentError,
      );
    });

    test('a stale selected id falls back to the first site', () {
      final SiteBook b = SiteBook(
        sites: <ObservingSite>[_site('a'), _site('b')],
        selectedId: 'gone',
      );
      expect(b.selectedId, 'a');
    });

    test('sites list cannot be changed from outside', () {
      final SiteBook b = SiteBook().put(_site('a'));
      expect(() => b.sites.add(_site('b')), throwsUnsupportedError);
    });

    test('JSON round trip', () {
      final SiteBook b = SiteBook()
          .put(_site('a'))
          .put(
            _site(
              'b',
              name: 'Mauna Kea',
              lat: 19.82,
              lon: -155.47,
              elev: 4205,
              zone: 'Pacific/Honolulu',
            ),
          )
          .select('b');
      final SiteBook back = SiteBook.parse(b.toJsonString());
      expect(back.sites, b.sites);
      expect(back.selectedId, 'b');
      expect(jsonDecode(b.toJsonString()), containsPair('formatVersion', 1));
    });

    test('parse refuses broken or newer files', () {
      final String good = SiteBook().put(_site('a')).toJsonString();
      final Map<String, Object?> json =
          jsonDecode(good) as Map<String, Object?>;
      for (final String bad in <String>[
        '',
        'null',
        '[]',
        '{"formatVersion":1,"selected":null}',
        jsonEncode(<String, Object?>{...json, 'formatVersion': 2}),
        jsonEncode(<String, Object?>{...json, 'formatVersion': '1'}),
        jsonEncode(<String, Object?>{...json, 'selected': 5}),
        jsonEncode(<String, Object?>{
          ...json,
          'sites': <Object?>[_site('a').toJson(), _site('a').toJson()],
        }),
        good.substring(0, good.length - 3),
      ]) {
        expect(() => SiteBook.parse(bad), throwsFormatException, reason: bad);
      }
    });
  });
}
