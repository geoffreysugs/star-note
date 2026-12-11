import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/time_zone_grid.dart';
import 'package:star_note/core/geo/time_zone_rules.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final TimeZoneGrid grid = TimeZoneGrid.parse(
    File('assets/geo/timezones.bin').readAsBytesSync(),
  );

  String at(double lat, double lon) =>
      grid.zoneAt(latitudeDeg: lat, longitudeDeg: lon);

  test('header', () {
    expect(grid.release, '2026f');
    expect(grid.depth, 9);
    expect(grid.zones, hasLength(301));
    expect(grid.zones, contains('Asia/Taipei'));
  });

  test('every zone in the grid exists in the bundled tz database', () {
    final List<String> missing = <String>[
      for (final String z in grid.zones)
        if (!TimeZoneRules.isKnown(z)) z,
    ];
    expect(missing, isEmpty);
    for (int h = -12; h <= 12; h++) {
      expect(
        TimeZoneRules.isKnown(TimeZoneGrid.nauticalZone(h * 15.0)),
        isTrue,
        reason: 'nautical zone for ${h * 15}°',
      );
    }
  });

  // Cities and observing sites, with their zones from the tz database's
  // zone1970.tab (the grid merges zones that agree since 1970, so Tromsø
  // shares Europe/Berlin).
  const List<(String, double, double, String)> places =
      <(String, double, double, String)>[
        ('Taipei', 25.033, 121.565, 'Asia/Taipei'),
        ('Hehuanshan', 24.137, 121.271, 'Asia/Taipei'),
        ('Kinmen', 24.436, 118.318, 'Asia/Taipei'),
        ('Hong Kong', 22.282, 114.158, 'Asia/Hong_Kong'),
        ('Shenzhen', 22.543, 114.058, 'Asia/Shanghai'),
        ('Kashgar', 39.470, 75.990, 'Asia/Urumqi'),
        ('Tokyo', 35.690, 139.692, 'Asia/Tokyo'),
        ('Delhi', 28.614, 77.209, 'Asia/Kolkata'),
        ('Kathmandu', 27.717, 85.324, 'Asia/Kathmandu'),
        ('Sydney', -33.868, 151.209, 'Australia/Sydney'),
        ('Broken Hill', -31.953, 141.453, 'Australia/Broken_Hill'),
        ('Lord Howe Island', -31.554, 159.083, 'Australia/Lord_Howe'),
        ('Siding Spring', -31.273, 149.064, 'Australia/Sydney'),
        ('Tromsø', 69.649, 18.956, 'Europe/Berlin'),
        ('Longyearbyen', 78.223, 15.647, 'Europe/Berlin'),
        ('London', 51.507, -0.128, 'Europe/London'),
        ('La Palma (ORM)', 28.757, -17.885, 'Atlantic/Canary'),
        ('Badajoz', 38.879, -6.970, 'Europe/Madrid'),
        ('Elvas', 38.881, -7.163, 'Europe/Lisbon'),
        ('New York', 40.713, -74.006, 'America/New_York'),
        ('Flagstaff', 35.198, -111.651, 'America/Phoenix'),
        ('Mauna Kea', 19.821, -155.468, 'Pacific/Honolulu'),
        ('Cerro Paranal', -24.627, -70.404, 'America/Santiago'),
        ('Quito', -0.180, -78.468, 'America/Guayaquil'),
        ('St. John\'s', 47.562, -52.713, 'America/St_Johns'),
        ('Chatham Islands', -43.954, -176.560, 'Pacific/Chatham'),
        ('Suva, Fiji', -18.142, 178.442, 'Pacific/Fiji'),
        ('Taveuni, Fiji (east of 180°)', -16.800, -179.950, 'Pacific/Fiji'),
        ('Anadyr', 64.734, 177.514, 'Asia/Anadyr'),
        ('Adak', 51.880, -176.658, 'America/Adak'),
        ('Kiritimati', 1.870, -157.430, 'Pacific/Kiritimati'),
        ('Apia', -13.833, -171.767, 'Pacific/Apia'),
        ('McMurdo', -77.846, 166.676, 'Pacific/Auckland'),
      ];

  for (final (String name, double lat, double lon, String zone) in places) {
    test('$name → $zone', () => expect(at(lat, lon), zone));
  }

  test('open sea falls back to the nautical zone', () {
    expect(at(5, -140), 'Etc/GMT+9');
    expect(at(-30, -25), 'Etc/GMT+2');
    expect(at(40, -40), 'Etc/GMT+3');
  });

  test('nautical zones use the inverted tz sign and wrap at 180°', () {
    expect(TimeZoneGrid.nauticalZone(0), 'Etc/GMT');
    expect(TimeZoneGrid.nauticalZone(7.4), 'Etc/GMT');
    expect(TimeZoneGrid.nauticalZone(120), 'Etc/GMT-8');
    expect(TimeZoneGrid.nauticalZone(-75), 'Etc/GMT+5');
    expect(TimeZoneGrid.nauticalZone(179), 'Etc/GMT-12');
    expect(TimeZoneGrid.nauticalZone(-179), 'Etc/GMT+12');
    expect(TimeZoneGrid.nauticalZone(181), 'Etc/GMT+12');
  });

  test('edges of the map do not throw', () {
    for (final double lat in <double>[90, 89.999, -89.999, -90]) {
      for (final double lon in <double>[-180, -0.0, 179.9999, 180, 540]) {
        expect(at(lat, lon), isNotEmpty);
      }
    }
    expect(() => at(double.nan, 0), throwsArgumentError);
  });

  test('180° and −180° are the same meridian', () {
    expect(at(-16.8, 180), at(-16.8, -180));
    expect(at(65, 180), at(65, -180));
  });

  test('rejects damaged files', () {
    final Uint8List good = File('assets/geo/timezones.bin').readAsBytesSync();
    expect(
      () => TimeZoneGrid.parse(Uint8List.fromList(<int>[1, 2, 3])),
      throwsFormatException,
    );
    final Uint8List wrongMagic = Uint8List.fromList(good)..[0] = 0x58;
    expect(() => TimeZoneGrid.parse(wrongMagic), throwsFormatException);
    final Uint8List truncated = Uint8List.sublistView(good, 0, good.length - 4);
    expect(() => TimeZoneGrid.parse(truncated), throwsFormatException);
  });

  test('is bundled as an app asset', () async {
    final ByteData data = await rootBundle.load('assets/geo/timezones.bin');
    final TimeZoneGrid bundled = TimeZoneGrid.parse(data.buffer.asUint8List());
    expect(
      bundled.zoneAt(latitudeDeg: 25.033, longitudeDeg: 121.565),
      'Asia/Taipei',
    );
  });

  test('a lookup is fast enough to run on every map tap', () {
    final Stopwatch sw = Stopwatch()..start();
    int n = 0;
    for (double lat = -89.5; lat < 90; lat += 1) {
      for (double lon = -179.5; lon < 180; lon += 1) {
        n += at(lat, lon).length;
      }
    }
    sw.stop();
    expect(n, greaterThan(0));
    // 64,800 lookups; a few ms on a desktop.
    expect(sw.elapsedMilliseconds, lessThan(1000));
  });
}
